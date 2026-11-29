# OPS-T-04 - encrypted PostgreSQL backup (local/dev drill).
# Dumps via the server's own pg_dump (inside the container, no version skew),
# copies the plaintext dump out just long enough to encrypt it, then deletes it.
# Never writes an unencrypted dump to disk outside the container.
[CmdletBinding()]
param(
    [string]$ContainerName = "smartsecurity-postgres",
    [string]$EnvFile,
    [string]$OutDir
)

$ErrorActionPreference = "Stop"
if (-not $EnvFile) { $EnvFile = Join-Path $PSScriptRoot "..\.env" }
if (-not $OutDir) { $OutDir = Join-Path $PSScriptRoot "..\backups" }

. (Join-Path $PSScriptRoot "lib\OpsAlert.ps1")
. (Join-Path $PSScriptRoot "lib\OpsCrypto.ps1")

function Write-Alert {
    param([string]$Message)
    Send-OpsAlert -Source "ops-t04-backup" -Level "critical" -Event "backup_failed" -Detail $Message | Out-Null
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

try {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $envMap = Read-DotEnv $EnvFile
    $pgUser = if ($envMap["POSTGRES_USER"]) { $envMap["POSTGRES_USER"] } else { "ss_dev" }
    $pgDb = if ($envMap["POSTGRES_DB"]) { $envMap["POSTGRES_DB"] } else { "esp32_security_dev" }
    $encPassword = $envMap["BACKUP_ENCRYPTION_PASSWORD"]
    if (-not $encPassword) {
        throw "BACKUP_ENCRYPTION_PASSWORD missing from $EnvFile"
    }

    $running = docker ps --filter "name=^${ContainerName}$" --format "{{.Names}}" 2>$null
    if ($running -ne $ContainerName) {
        throw "container '$ContainerName' is not running"
    }

    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $remoteDump = "/tmp/opst04-backup-$stamp.dump"
    $localPlain = Join-Path $OutDir "pg-$stamp.dump"
    $localEnc = Join-Path $OutDir "pg-$stamp.dump.enc"

    docker exec $ContainerName sh -c "pg_dump -U $pgUser -d $pgDb --format=custom --no-owner --no-privileges -f $remoteDump"
    if ($LASTEXITCODE -ne 0) { throw "pg_dump exited with code $LASTEXITCODE" }

    docker cp "${ContainerName}:${remoteDump}" $localPlain
    if ($LASTEXITCODE -ne 0) { throw "docker cp of dump failed" }
    Protect-FileToOwnerOnly -Path $localPlain | Out-Null

    docker exec $ContainerName rm -f $remoteDump | Out-Null

    $env:OPST04_BACKUP_PASSWORD = $encPassword
    try {
        openssl enc -aes-256-cbc -pbkdf2 -salt -in $localPlain -out $localEnc -pass env:OPST04_BACKUP_PASSWORD
        if ($LASTEXITCODE -ne 0) { throw "openssl encryption exited with code $LASTEXITCODE" }
    } finally {
        Remove-Item Env:\OPST04_BACKUP_PASSWORD -ErrorAction SilentlyContinue
    }

    Remove-Item $localPlain -Force

    $hash = (Get-FileHash -Path $localEnc -Algorithm SHA256).Hash.ToLower()
    $hash | Set-Content -Path "$localEnc.sha256" -Encoding ascii -NoNewline
    # HMAC-SHA256 keyed with the backup passphrase: unlike the plain SHA-256
    # above, an attacker without the passphrase cannot forge a matching HMAC
    # after tampering with the ciphertext. See lib/OpsCrypto.ps1 for why.
    $hmacHex = Get-HmacSha256Hex -Path $localEnc -Key $encPassword
    $hmacHex | Set-Content -Path "$localEnc.hmac" -Encoding ascii -NoNewline
    $sizeBytes = (Get-Item $localEnc).Length
    $sw.Stop()

    $manifest = [ordered]@{
        createdAtUtc   = (Get-Date).ToUniversalTime().ToString("o")
        database       = $pgDb
        container      = $ContainerName
        file           = (Split-Path $localEnc -Leaf)
        sha256         = $hash
        hmacSha256     = $hmacHex
        sizeBytes      = $sizeBytes
        durationSeconds = [math]::Round($sw.Elapsed.TotalSeconds, 3)
        cipher         = "aes-256-cbc-pbkdf2"
    }
    $manifestPath = "$localEnc.manifest.json"
    ($manifest | ConvertTo-Json) | Set-Content -Path $manifestPath -Encoding utf8

    Write-Host "PASS: encrypted backup written: $localEnc ($sizeBytes bytes, $($manifest.durationSeconds)s)" -ForegroundColor Green
    [pscustomobject]$manifest | Add-Member -NotePropertyName Path -NotePropertyValue $localEnc -PassThru
}
catch {
    Write-Alert $_.Exception.Message
    exit 1
}
