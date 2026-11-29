# OPS-T-04 - archive broker/ACL/TLS config from the local secure source
# (ops/mosquitto + ops/tls, both gitignored and never committed) into an
# encrypted bundle. This demonstrates restorability of OPERATIONAL CONFIG
# only; it is not a substitute for the environment's own secret manager.
[CmdletBinding()]
param(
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
    Send-OpsAlert -Source "ops-t04-broker-backup" -Level "critical" -Event "broker_backup_failed" -Detail $Message | Out-Null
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
    $opsRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
    $sources = @(
        (Join-Path $opsRoot "mosquitto\mosquitto.conf"),
        (Join-Path $opsRoot "mosquitto\acl"),
        (Join-Path $opsRoot "mosquitto\passwd"),
        (Join-Path $opsRoot "tls\server\ca.crt"),
        (Join-Path $opsRoot "tls\server\server.crt"),
        (Join-Path $opsRoot "tls\server\server.key")
    )
    foreach ($s in $sources) {
        if (-not (Test-Path $s)) { throw "expected source file missing: $s" }
    }

    $envMap = Read-DotEnv $EnvFile
    $encPassword = $envMap["BACKUP_ENCRYPTION_PASSWORD"]
    if (-not $encPassword) { throw "BACKUP_ENCRYPTION_PASSWORD missing from $EnvFile" }

    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $stageDir = Join-Path $OutDir "broker-config-stage-$stamp"
    New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
    foreach ($s in $sources) {
        $dest = Join-Path $stageDir ([System.IO.Path]::GetFileName($s))
        Copy-Item $s -Destination $dest
        Protect-FileToOwnerOnly -Path $dest | Out-Null
    }

    $manifestLines = foreach ($s in $sources) {
        $h = (Get-FileHash -Path $s -Algorithm SHA256).Hash.ToLower()
        "$([System.IO.Path]::GetFileName($s))  $h"
    }
    $manifestLines | Set-Content -Path (Join-Path $stageDir "SHA256SUMS.txt") -Encoding ascii

    $tarPath = Join-Path $OutDir "broker-config-$stamp.tar"
    tar -cf $tarPath -C $stageDir .
    if ($LASTEXITCODE -ne 0) { throw "tar archive creation failed" }
    Remove-Item $stageDir -Recurse -Force
    Protect-FileToOwnerOnly -Path $tarPath | Out-Null

    $encPath = "$tarPath.enc"
    $env:OPST04_BACKUP_PASSWORD = $encPassword
    try {
        openssl enc -aes-256-cbc -pbkdf2 -salt -in $tarPath -out $encPath -pass env:OPST04_BACKUP_PASSWORD
        if ($LASTEXITCODE -ne 0) { throw "openssl encryption of broker config archive failed" }
    } finally {
        Remove-Item Env:\OPST04_BACKUP_PASSWORD -ErrorAction SilentlyContinue
    }
    Remove-Item $tarPath -Force

    $hash = (Get-FileHash -Path $encPath -Algorithm SHA256).Hash.ToLower()
    $hash | Set-Content -Path "$encPath.sha256" -Encoding ascii -NoNewline
    $hmacHex = Get-HmacSha256Hex -Path $encPath -Key $encPassword
    $hmacHex | Set-Content -Path "$encPath.hmac" -Encoding ascii -NoNewline

    Write-Host "PASS: broker config archive written: $encPath" -ForegroundColor Green
    [pscustomobject]@{ Path = $encPath; Sha256 = $hash; HmacSha256 = $hmacHex }
}
catch {
    Write-Alert $_.Exception.Message
    exit 1
}
