# OPS-T-04 acceptance drill (local). Does not touch production data, does not
# delete any volume, does not mutate smartsecurity-postgres beyond a scratch
# marker table it creates and drops itself. Extended for the final gap-closure
# round with: HMAC tamper-detection proof, and real alert delivery via the
# shared local receiver (see lib/OpsAlert.ps1 / Start-LocalAlertReceiver.ps1).
[CmdletBinding()]
param(
    [string]$ContainerName = "smartsecurity-postgres",
    [string]$EnvFile,
    [int]$ReceiverPort = 8799
)

$ErrorActionPreference = "Stop"
$opsRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $opsRoot
if (-not $EnvFile) { $EnvFile = Join-Path $opsRoot ".env" }
$receiverUrl = "http://127.0.0.1:$ReceiverPort/alert"

function Read-DotEnv {
    param([string]$Path)
    $map = @{}
    Get-Content $Path | ForEach-Object {
        $line = $_.Trim()
        if (-not $line -or $line.StartsWith("#")) { return }
        $idx = $line.IndexOf("=")
        if ($idx -lt 1) { return }
        $map[$line.Substring(0, $idx).Trim()] = $line.Substring($idx + 1).Trim()
    }
    return $map
}

$results = [System.Collections.Generic.List[object]]::new()
function Add-Step {
    param([string]$Name, [bool]$Pass, [string]$Detail)
    $results.Add([pscustomobject]@{ Name = $Name; Pass = $Pass; Detail = $Detail })
    Write-Host ("[{0}] {1} - {2}" -f ($(if ($Pass) { "PASS" } else { "FAIL" })), $Name, $Detail) -ForegroundColor ($(if ($Pass) { "Green" } else { "Red" }))
}

$envMap = Read-DotEnv $EnvFile
$pgUser = if ($envMap["POSTGRES_USER"]) { $envMap["POSTGRES_USER"] } else { "ss_dev" }
$pgDb = if ($envMap["POSTGRES_DB"]) { $envMap["POSTGRES_DB"] } else { "esp32_security_dev" }
$markerId = [guid]::NewGuid().ToString()
$markerNote = "OPS-T-04 drill $(Get-Date -Format o)"

$monitoringDir = Join-Path $opsRoot "monitoring"
New-Item -ItemType Directory -Force -Path $monitoringDir | Out-Null
$alertsFile = Join-Path $monitoringDir "alerts-received.jsonl"
Remove-Item $alertsFile -ErrorAction SilentlyContinue

# --- 0: start the shared local alert receiver ---
$receiverJob = Start-Job -ScriptBlock {
    param($scriptPath, $port, $duration)
    & powershell -NoProfile -ExecutionPolicy Bypass -File $scriptPath -Port $port -DurationSeconds $duration
} -ArgumentList (Join-Path $PSScriptRoot "Start-LocalAlertReceiver.ps1"), $ReceiverPort, 60
Start-Sleep -Seconds 4
Add-Step "local-alert-receiver-started" ($receiverJob.State -eq "Running") "job state=$($receiverJob.State)"

# --- 1: seed a disposable marker row in the live dev database ---
try {
    docker exec $ContainerName psql -U $pgUser -d $pgDb -c `
        "CREATE TABLE IF NOT EXISTS ops_backup_drill (id uuid PRIMARY KEY, created_at timestamptz NOT NULL DEFAULT now(), note text);" | Out-Null
    docker exec $ContainerName psql -U $pgUser -d $pgDb -c `
        "INSERT INTO ops_backup_drill (id, note) VALUES ('$markerId', '$markerNote');" | Out-Null
    Add-Step "seed-marker-row" $true "inserted id=$markerId"
}
catch {
    Add-Step "seed-marker-row" $false $_.Exception.Message
    exit 1
}

# --- 2: encrypted backup of PostgreSQL (now with SHA-256 + HMAC sidecars) ---
$backupResult = & (Join-Path $PSScriptRoot "Backup-Postgres.ps1") -ContainerName $ContainerName -EnvFile $EnvFile
$backupOk = $LASTEXITCODE -eq 0 -or ($backupResult -and $backupResult.Path)
Add-Step "encrypted-postgres-backup" ([bool]$backupOk) $(if ($backupOk) { "file=$($backupResult.Path) duration=$($backupResult.DurationSeconds)s size=$($backupResult.SizeBytes)B" } else { "backup script failed" })
if (-not $backupOk) { exit 1 }
Add-Step "backup-has-hmac-sidecar" (Test-Path "$($backupResult.Path).hmac") "$($backupResult.Path).hmac"

# --- 3: restore into an isolated throwaway container and verify ---
$restoreResult = & (Join-Path $PSScriptRoot "Restore-Postgres.ps1") -BackupFile $backupResult.Path -EnvFile $EnvFile
$restoreOk = $LASTEXITCODE -eq 0 -or ($restoreResult -and $restoreResult.RowCount -ge 1)
Add-Step "restore-drill-verified" ([bool]$restoreOk) $(if ($restoreOk) { "rows=$($restoreResult.RowCount) RTO_drill=$($restoreResult.DurationSeconds)s" } else { "restore script failed" })
docker rm -f smartsecurity-opst04-restore 2>$null | Out-Null

# --- 4: tamper-detection proof. This specifically exercises what a bare
#     SHA-256 sidecar CANNOT catch: an attacker who can modify the .enc file
#     can also just recompute a matching SHA-256 (no secret needed) and
#     replace that sidecar. So this test tampers the ciphertext AND forges a
#     matching .sha256 (simulating exactly that attacker), then leaves the
#     .hmac sidecar as the untouched original - which the attacker cannot
#     forge without the backup passphrase. The original backup file itself
#     is never touched; only a throwaway copy is. ---
$tamperedCopy = "$($backupResult.Path).tampered-test-copy"
Copy-Item $backupResult.Path $tamperedCopy -Force
Copy-Item "$($backupResult.Path).hmac" "$tamperedCopy.hmac" -Force -ErrorAction SilentlyContinue
$bytes = [System.IO.File]::ReadAllBytes($tamperedCopy)
$flipIndex = [math]::Floor($bytes.Length / 2)
$bytes[$flipIndex] = $bytes[$flipIndex] -bxor 0xFF
[System.IO.File]::WriteAllBytes($tamperedCopy, $bytes)
# Forge a matching SHA-256 for the tampered file (no secret required for
# this step - that's exactly the property HMAC fixes).
(Get-FileHash -Path $tamperedCopy -Algorithm SHA256).Hash.ToLower() | Set-Content -Path "$tamperedCopy.sha256" -Encoding ascii -NoNewline

$tamperOutput = & (Join-Path $PSScriptRoot "Restore-Postgres.ps1") -BackupFile $tamperedCopy -EnvFile $EnvFile -TargetContainerName "smartsecurity-opst04-tamper-test" *>&1
$tamperExit = $LASTEXITCODE
$tamperDetected = ($tamperOutput | Out-String) -match "TAMPER DETECTED"
Add-Step "tamper-detected-and-restore-refused" ([bool]($tamperExit -ne 0 -and $tamperDetected)) "exit=$tamperExit tamperMessagePresent=$tamperDetected"
docker rm -f smartsecurity-opst04-tamper-test 2>$null | Out-Null
Remove-Item $tamperedCopy, "$tamperedCopy.sha256", "$tamperedCopy.hmac" -ErrorAction SilentlyContinue

# --- 5: drop the marker table from the live dev database (leave it clean) ---
try {
    docker exec $ContainerName psql -U $pgUser -d $pgDb -c "DROP TABLE IF EXISTS ops_backup_drill;" | Out-Null
    Add-Step "cleanup-marker-row" $true "ops_backup_drill dropped from $pgDb"
}
catch {
    Add-Step "cleanup-marker-row" $false $_.Exception.Message
}

# --- 6: broker/ACL/TLS config backup + restore + integrity verify ---
$brokerBackup = & (Join-Path $PSScriptRoot "Backup-BrokerConfig.ps1") -EnvFile $EnvFile
$brokerBackupOk = $LASTEXITCODE -eq 0 -or ($brokerBackup -and $brokerBackup.Path)
Add-Step "broker-config-backup" ([bool]$brokerBackupOk) $(if ($brokerBackupOk) { "file=$($brokerBackup.Path)" } else { "broker backup failed" })

if ($brokerBackupOk) {
    $brokerRestore = & (Join-Path $PSScriptRoot "Restore-BrokerConfig.ps1") -ArchiveFile $brokerBackup.Path -EnvFile $EnvFile
    $brokerRestoreOk = $LASTEXITCODE -eq 0 -or ($brokerRestore -and $brokerRestore.FilesVerified -gt 0)
    Add-Step "broker-config-restore-verified" ([bool]$brokerRestoreOk) $(if ($brokerRestoreOk) { "files=$($brokerRestore.FilesVerified) aclLines=$($brokerRestore.AclRuleLines)" } else { "broker restore verification failed" })
}

# --- 7: negative test - backup against a nonexistent container must exit
#     non-zero AND deliver an alert through the real local channel. ---
& (Join-Path $PSScriptRoot "Backup-Postgres.ps1") -ContainerName "smartsecurity-does-not-exist" -EnvFile $EnvFile | Out-Null
$alertExit = $LASTEXITCODE
Start-Sleep -Seconds 1
$deliveredFailureAlerts = if (Test-Path $alertsFile) { Get-Content $alertsFile | Where-Object { $_ -match "backup_failed" } } else { @() }
Add-Step "backup-failure-alert-delivered-to-channel" ([bool]($alertExit -ne 0 -and @($deliveredFailureAlerts).Count -gt 0)) "exit=$alertExit delivered=$(@($deliveredFailureAlerts).Count)"

Stop-Job $receiverJob -ErrorAction SilentlyContinue | Out-Null
Receive-Job $receiverJob -ErrorAction SilentlyContinue | Out-Null
Remove-Job $receiverJob -Force -ErrorAction SilentlyContinue | Out-Null

# --- Summary ---
Write-Host ""
$failed = @($results | Where-Object { -not $_.Pass })
Write-Host ("OPS-T-04 drill: {0} passed, {1} failed, {2} total" -f ($results.Count - $failed.Count), $failed.Count, $results.Count)

$summary = [ordered]@{
    ranAtUtc        = (Get-Date).ToUniversalTime().ToString("o")
    steps           = $results
    rtoDrillSeconds = $restoreResult.DurationSeconds
    rpoNote         = "RPO is a function of backup schedule frequency, not of this single drill; see BACKUP-AND-RESTORE.md"
}
New-Item -ItemType Directory -Force -Path (Join-Path $opsRoot "tmp") | Out-Null
($summary | ConvertTo-Json -Depth 5) | Set-Content -Path (Join-Path $opsRoot "tmp\opst04-drill-result.json") -Encoding utf8

if ($failed.Count -gt 0) { exit 1 }
exit 0
