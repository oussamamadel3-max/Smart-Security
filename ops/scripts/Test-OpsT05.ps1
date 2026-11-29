# OPS-T-05 acceptance drill (local), extended for the final gap-closure round:
# - point-in-time health/disk/secrets checks (original drill)
# - a real local alert-delivery channel (HTTP receiver), not console-only
# - a monitoring cycle that persists metrics + regenerates a dashboard
# - negative tests proving FAILURE DETECTION and RECOVERY via delivered alerts
# Stops mosquitto temporarily to prove failure detection, then restarts it and
# waits for it to be healthy again before finishing - never leaves the local
# dev stack in a broken state.
[CmdletBinding()]
param(
    [string]$EnvFile,
    [int]$ReceiverPort = 8799
)

$ErrorActionPreference = "Stop"
$opsRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $opsRoot
if (-not $EnvFile) { $EnvFile = Join-Path $opsRoot ".env" }

$results = [System.Collections.Generic.List[object]]::new()
function Add-Step {
    param([string]$Name, [bool]$Pass, [string]$Detail)
    $results.Add([pscustomobject]@{ Name = $Name; Pass = $Pass; Detail = $Detail })
    Write-Host ("[{0}] {1} - {2}" -f ($(if ($Pass) { "PASS" } else { "FAIL" })), $Name, $Detail) -ForegroundColor ($(if ($Pass) { "Green" } else { "Red" }))
}

function Read-DotEnv {
    param([string]$Path)
    $map = @{}
    if (-not (Test-Path $Path)) { return $map }
    Get-Content $Path | ForEach-Object {
        $line = $_.Trim()
        if (-not $line -or $line.StartsWith("#")) { return }
        $idx = $line.IndexOf("=")
        if ($idx -lt 1) { return }
        $map[$line.Substring(0, $idx).Trim()] = $line.Substring($idx + 1).Trim()
    }
    return $map
}
$envMap = Read-DotEnv $EnvFile
$receiverUrl = "http://127.0.0.1:$ReceiverPort/alert"
$monitoringDir = Join-Path $opsRoot "monitoring"
New-Item -ItemType Directory -Force -Path $monitoringDir | Out-Null
$alertsFile = Join-Path $monitoringDir "alerts-received.jsonl"
Remove-Item $alertsFile -ErrorAction SilentlyContinue
Remove-Item (Join-Path $monitoringDir ".state.json") -ErrorAction SilentlyContinue

# --- 1) point-in-time checks (unchanged from the first OPS-T-05 pass) ---
$pgHealth = docker inspect --format '{{.State.Health.Status}}' smartsecurity-postgres 2>$null
$mqHealth = docker inspect --format '{{.State.Health.Status}}' smartsecurity-mosquitto 2>$null
Add-Step "postgres-health" ($pgHealth -eq "healthy") "status=$pgHealth"
Add-Step "mosquitto-health" ($mqHealth -eq "healthy") "status=$mqHealth"

try {
    $pgSize = docker exec smartsecurity-postgres psql -U $($envMap["POSTGRES_USER"]) -d $($envMap["POSTGRES_DB"]) -tA -c "SELECT pg_size_pretty(pg_database_size(current_database()));" 2>$null
    Add-Step "postgres-disk-usage-observable" ($LASTEXITCODE -eq 0 -and $pgSize) "size=$($pgSize.Trim())"
} catch { Add-Step "postgres-disk-usage-observable" $false $_.Exception.Message }

try {
    $tcp = Test-NetConnection -ComputerName 127.0.0.1 -Port 1883 -WarningAction SilentlyContinue
    Add-Step "mosquitto-tcp-reachable" ([bool]$tcp.TcpTestSucceeded) "port=1883 reachable=$($tcp.TcpTestSucceeded)"
} catch { Add-Step "mosquitto-tcp-reachable" $false $_.Exception.Message }

$secretValues = @($envMap["POSTGRES_PASSWORD"], $envMap["MQTT_SRV_PASSWORD"], $envMap["MQTT_DEVA_PASSWORD"], $envMap["MQTT_DEVB_PASSWORD"]) | Where-Object { $_ -and $_.Trim() -ne "" }
$pgLogs = cmd /c "docker logs smartsecurity-postgres 2>&1" | Out-String
$mqLogs = cmd /c "docker logs smartsecurity-mosquitto 2>&1" | Out-String
$leak = $false
foreach ($s in $secretValues) { if ($pgLogs.Contains($s) -or $mqLogs.Contains($s)) { $leak = $true } }
Add-Step "no-secrets-in-container-logs" (-not $leak) "checked $($secretValues.Count) known local secret values against live container logs"

$conventionDoc = Join-Path $opsRoot "docs\OBSERVABILITY-AND-CORRELATION-ID.md"
Add-Step "correlation-id-convention-documented" (Test-Path $conventionDoc) $conventionDoc

# --- 2) start the local alert receiver in the background ---
$receiverJob = Start-Job -ScriptBlock {
    param($scriptPath, $port, $duration)
    & powershell -NoProfile -ExecutionPolicy Bypass -File $scriptPath -Port $port -DurationSeconds $duration
} -ArgumentList (Join-Path $PSScriptRoot "Start-LocalAlertReceiver.ps1"), $ReceiverPort, 120
Start-Sleep -Seconds 2
Add-Step "local-alert-receiver-started" ($receiverJob.State -eq "Running") "job state=$($receiverJob.State)"

# --- 3) baseline monitoring cycles while everything is healthy: no alert should fire ---
& (Join-Path $PSScriptRoot "Invoke-OpsT05MonitorCycle.ps1") -EnvFile $EnvFile -ReceiverUrl $receiverUrl | Out-Null
Start-Sleep -Milliseconds 500
& (Join-Path $PSScriptRoot "Invoke-OpsT05MonitorCycle.ps1") -EnvFile $EnvFile -ReceiverUrl $receiverUrl | Out-Null
Start-Sleep -Seconds 1
$baselineAlertCount = if (Test-Path $alertsFile) { (Get-Content $alertsFile | Measure-Object -Line).Lines } else { 0 }
Add-Step "steady-state-no-false-alerts" ($baselineAlertCount -eq 0) "alerts after 2 healthy cycles = $baselineAlertCount (edge-triggered: must be 0)"

# --- 4) negative test: stop mosquitto, run a cycle, expect a delivered DOWN alert ---
docker stop smartsecurity-mosquitto | Out-Null
Start-Sleep -Seconds 2
& (Join-Path $PSScriptRoot "Invoke-OpsT05MonitorCycle.ps1") -EnvFile $EnvFile -ReceiverUrl $receiverUrl | Out-Null
Start-Sleep -Seconds 1
$downAlerts = if (Test-Path $alertsFile) { Get-Content $alertsFile | Where-Object { $_ -match "mosquitto_tcp_down" -or $_ -match "mosquitto_health_down" } } else { @() }
Add-Step "failure-detected-and-alert-delivered" (@($downAlerts).Count -gt 0) "delivered down-alerts: $(@($downAlerts).Count)"

# --- 5) recovery: restart mosquitto, wait healthy, run a cycle, expect a delivered RECOVERED alert ---
docker start smartsecurity-mosquitto | Out-Null
$recovered = $false
for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    $h = docker inspect --format '{{.State.Health.Status}}' smartsecurity-mosquitto 2>$null
    $tcpNow = (Test-NetConnection -ComputerName 127.0.0.1 -Port 1883 -WarningAction SilentlyContinue).TcpTestSucceeded
    if ($h -eq "healthy" -and $tcpNow) { $recovered = $true; break }
}
Add-Step "mosquitto-restarted-healthy" $recovered "waited up to 30s"

& (Join-Path $PSScriptRoot "Invoke-OpsT05MonitorCycle.ps1") -EnvFile $EnvFile -ReceiverUrl $receiverUrl | Out-Null
Start-Sleep -Seconds 1
$recoveredAlerts = if (Test-Path $alertsFile) { Get-Content $alertsFile | Where-Object { $_ -match "_recovered" } } else { @() }
Add-Step "recovery-detected-and-alert-delivered" (@($recoveredAlerts).Count -gt 0) "delivered recovered-alerts: $(@($recoveredAlerts).Count)"

# --- 6) dashboard + metrics history actually exist and are non-empty ---
$metricsFile = Join-Path $monitoringDir "metrics.jsonl"
$dashboardFile = Join-Path $monitoringDir "dashboard.html"
$metricsLines = if (Test-Path $metricsFile) { (Get-Content $metricsFile | Measure-Object -Line).Lines } else { 0 }
Add-Step "metrics-history-persisted" ($metricsLines -ge 4) "lines=$metricsLines (expect >= 4 cycles run above)"
Add-Step "dashboard-regenerated" ((Test-Path $dashboardFile) -and (Get-Item $dashboardFile).Length -gt 500) $dashboardFile

# --- 7) stop the receiver cleanly ---
Stop-Job $receiverJob -ErrorAction SilentlyContinue | Out-Null
Receive-Job $receiverJob -ErrorAction SilentlyContinue | Out-Null
Remove-Job $receiverJob -Force -ErrorAction SilentlyContinue | Out-Null

# --- Summary ---
Write-Host ""
$failed = @($results | Where-Object { -not $_.Pass })
Write-Host ("OPS-T-05 drill: {0} passed, {1} failed, {2} total" -f ($results.Count - $failed.Count), $failed.Count, $results.Count)
if ($failed.Count -gt 0) { exit 1 }
exit 0
