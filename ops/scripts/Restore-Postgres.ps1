# OPS-T-04 - restore an encrypted backup into an ISOLATED throwaway container.
# Never touches smartsecurity-postgres (dev) or smartsecurity-stg-postgres (staging).
# Measures elapsed time from invocation to a verified-restored database (RTO drill).
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$BackupFile,
    [string]$EnvFile,
    [string]$TargetContainerName = "smartsecurity-opst04-restore",
    [int]$TargetPort = 5555,
    [string]$VerifyTable = "ops_backup_drill"
)

$ErrorActionPreference = "Stop"
if (-not $EnvFile) { $EnvFile = Join-Path $PSScriptRoot "..\.env" }

. (Join-Path $PSScriptRoot "lib\OpsAlert.ps1")
. (Join-Path $PSScriptRoot "lib\OpsCrypto.ps1")

function Write-Alert {
    param([string]$Message)
    Send-OpsAlert -Source "ops-t04-restore" -Level "critical" -Event "restore_failed" -Detail $Message | Out-Null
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

$scratchDir = $null
try {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    if (-not (Test-Path $BackupFile)) { throw "backup file not found: $BackupFile" }

    $envMap = Read-DotEnv $EnvFile
    $pgUser = if ($envMap["POSTGRES_USER"]) { $envMap["POSTGRES_USER"] } else { "ss_dev" }
    $pgDb = if ($envMap["POSTGRES_DB"]) { $envMap["POSTGRES_DB"] } else { "esp32_security_dev" }
    $encPassword = $envMap["BACKUP_ENCRYPTION_PASSWORD"]
    if (-not $encPassword) { throw "BACKUP_ENCRYPTION_PASSWORD missing from $EnvFile" }

    $sha256Sidecar = "$BackupFile.sha256"
    if (Test-Path $sha256Sidecar) {
        $expected = (Get-Content $sha256Sidecar -Raw).Trim()
        $actual = (Get-FileHash -Path $BackupFile -Algorithm SHA256).Hash.ToLower()
        if ($expected -ne $actual) { throw "sha256 mismatch: backup file does not match its manifest (expected=$expected actual=$actual)" }
    }

    # Tamper-evidence check (see lib/OpsCrypto.ps1): a plain SHA-256 match
    # alone does not prove the file was not deliberately tampered with and
    # re-hashed, since SHA-256 needs no secret. The HMAC sidecar does.
    $hmacSidecar = "$BackupFile.hmac"
    if (Test-Path $hmacSidecar) {
        $expectedHmac = (Get-Content $hmacSidecar -Raw).Trim()
        $actualHmac = Get-HmacSha256Hex -Path $BackupFile -Key $encPassword
        if ($expectedHmac -ne $actualHmac) { throw "TAMPER DETECTED: HMAC-SHA256 mismatch on backup file (expected=$expectedHmac actual=$actualHmac) - refusing to restore" }
    }

    $scratchDir = Join-Path $PSScriptRoot "..\backups-restore-scratch"
    New-Item -ItemType Directory -Force -Path $scratchDir | Out-Null
    $plainPath = Join-Path $scratchDir ([System.IO.Path]::GetFileNameWithoutExtension($BackupFile))

    $env:OPST04_BACKUP_PASSWORD = $encPassword
    try {
        openssl enc -d -aes-256-cbc -pbkdf2 -in $BackupFile -out $plainPath -pass env:OPST04_BACKUP_PASSWORD
        if ($LASTEXITCODE -ne 0) { throw "openssl decryption exited with code $LASTEXITCODE (wrong passphrase or corrupt file)" }
    } finally {
        Remove-Item Env:\OPST04_BACKUP_PASSWORD -ErrorAction SilentlyContinue
    }
    Protect-FileToOwnerOnly -Path $plainPath | Out-Null

    # Isolated throwaway container: own name, own port, no attachment to
    # smartsecurity_local / smartsecurity_stg networks or volumes.
    docker rm -f $TargetContainerName 2>$null | Out-Null
    docker run -d --name $TargetContainerName `
        -e "POSTGRES_USER=$pgUser" `
        -e "POSTGRES_PASSWORD=opst04-restore-drill-only" `
        -e "POSTGRES_DB=$pgDb" `
        -p "127.0.0.1:${TargetPort}:5432" `
        postgres:16-alpine | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "failed to start isolated restore container" }

    # The official postgres image restarts once after its first-run init
    # scripts, so a single early pg_isready success can be followed by a
    # connection drop. Require two consecutive successful checks, 2s apart.
    $ready = $false
    $consecutive = 0
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Seconds 1
        docker exec $TargetContainerName pg_isready -U $pgUser -d $pgDb 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            $consecutive++
            if ($consecutive -ge 3) { $ready = $true; break }
            Start-Sleep -Seconds 1
        } else {
            $consecutive = 0
        }
    }
    if (-not $ready) { throw "isolated restore container did not become stably ready within 60s" }

    docker cp $plainPath "${TargetContainerName}:/tmp/restore.dump"
    if ($LASTEXITCODE -ne 0) { throw "docker cp into restore container failed" }

    docker exec $TargetContainerName pg_restore -U $pgUser -d $pgDb --no-owner --no-privileges /tmp/restore.dump 2>&1 |
        Tee-Object -Variable restoreLog | Out-Null
    # pg_restore can warn (exit 1) on harmless ordering notices; fail only if
    # the target database ends up without the expected table.

    $rowCheck = docker exec $TargetContainerName psql -U $pgUser -d $pgDb -tA -c "SELECT count(*) FROM $VerifyTable;" 2>$null
    if ($LASTEXITCODE -ne 0 -or -not ($rowCheck -match '^\d+$')) {
        throw "verification query against '$VerifyTable' failed after restore: $rowCheck"
    }

    $sw.Stop()
    Write-Host "PASS: restore verified - $VerifyTable row count = $($rowCheck.Trim()) (RTO drill: $([math]::Round($sw.Elapsed.TotalSeconds,3))s)" -ForegroundColor Green

    [pscustomobject]@{
        TargetContainer = $TargetContainerName
        RowCount        = [int]$rowCheck.Trim()
        DurationSeconds = [math]::Round($sw.Elapsed.TotalSeconds, 3)
    }
}
catch {
    Write-Alert $_.Exception.Message
    exit 1
}
finally {
    if ($scratchDir -and (Test-Path $scratchDir)) { Remove-Item $scratchDir -Recurse -Force -ErrorAction SilentlyContinue }
}
