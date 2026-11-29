# OPS-T-04 - restore a broker/ACL/TLS config archive into a scratch directory
# and verify byte-for-byte integrity against the archived SHA256SUMS.txt.
# Does not overwrite the live ops/mosquitto or ops/tls directories.
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$ArchiveFile,
    [string]$EnvFile
)

$ErrorActionPreference = "Stop"
if (-not $EnvFile) { $EnvFile = Join-Path $PSScriptRoot "..\.env" }

. (Join-Path $PSScriptRoot "lib\OpsAlert.ps1")
. (Join-Path $PSScriptRoot "lib\OpsCrypto.ps1")

function Write-Alert {
    param([string]$Message)
    Send-OpsAlert -Source "ops-t04-broker-restore" -Level "critical" -Event "broker_restore_failed" -Detail $Message | Out-Null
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
    if (-not (Test-Path $ArchiveFile)) { throw "archive not found: $ArchiveFile" }

    $envMap = Read-DotEnv $EnvFile
    $encPassword = $envMap["BACKUP_ENCRYPTION_PASSWORD"]
    if (-not $encPassword) { throw "BACKUP_ENCRYPTION_PASSWORD missing from $EnvFile" }

    $sha256Sidecar = "$ArchiveFile.sha256"
    if (Test-Path $sha256Sidecar) {
        $expected = (Get-Content $sha256Sidecar -Raw).Trim()
        $actual = (Get-FileHash -Path $ArchiveFile -Algorithm SHA256).Hash.ToLower()
        if ($expected -ne $actual) { throw "sha256 mismatch on archive (expected=$expected actual=$actual)" }
    }

    $hmacSidecar = "$ArchiveFile.hmac"
    if (Test-Path $hmacSidecar) {
        $expectedHmac = (Get-Content $hmacSidecar -Raw).Trim()
        $actualHmac = Get-HmacSha256Hex -Path $ArchiveFile -Key $encPassword
        if ($expectedHmac -ne $actualHmac) { throw "TAMPER DETECTED: HMAC-SHA256 mismatch on broker config archive (expected=$expectedHmac actual=$actualHmac) - refusing to restore" }
    }

    $scratchDir = Join-Path $PSScriptRoot "..\backups-restore-scratch\broker-config"
    New-Item -ItemType Directory -Force -Path $scratchDir | Out-Null
    $tarPath = Join-Path $scratchDir "restored.tar"

    $env:OPST04_BACKUP_PASSWORD = $encPassword
    try {
        openssl enc -d -aes-256-cbc -pbkdf2 -in $ArchiveFile -out $tarPath -pass env:OPST04_BACKUP_PASSWORD
        if ($LASTEXITCODE -ne 0) { throw "openssl decryption failed (wrong passphrase or corrupt archive)" }
    } finally {
        Remove-Item Env:\OPST04_BACKUP_PASSWORD -ErrorAction SilentlyContinue
    }
    Protect-FileToOwnerOnly -Path $tarPath | Out-Null

    tar -xf $tarPath -C $scratchDir
    if ($LASTEXITCODE -ne 0) { throw "tar extraction failed" }
    foreach ($sensitive in @("passwd", "server.key")) {
        $p = Join-Path $scratchDir $sensitive
        if (Test-Path $p) { Protect-FileToOwnerOnly -Path $p | Out-Null }
    }

    $sumsFile = Join-Path $scratchDir "SHA256SUMS.txt"
    if (-not (Test-Path $sumsFile)) { throw "SHA256SUMS.txt missing from restored archive" }

    $mismatches = @()
    foreach ($line in Get-Content $sumsFile) {
        if (-not $line.Trim()) { continue }
        $parts = $line -split '\s+', 2
        $fileName = $parts[0]
        $expectedHash = $parts[1]
        $restoredPath = Join-Path $scratchDir $fileName
        if (-not (Test-Path $restoredPath)) { $mismatches += "$fileName : missing"; continue }
        $actualHash = (Get-FileHash -Path $restoredPath -Algorithm SHA256).Hash.ToLower()
        if ($actualHash -ne $expectedHash) { $mismatches += "$fileName : hash mismatch" }
    }

    if ($mismatches.Count -gt 0) {
        throw "integrity check failed for: $($mismatches -join '; ')"
    }

    $aclLineCount = (Get-Content (Join-Path $scratchDir "acl") | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') }).Count
    if ($aclLineCount -lt 1) { throw "restored acl file has no active rules" }

    Write-Host "PASS: broker config restored and verified byte-for-byte ($aclLineCount active ACL rule lines)" -ForegroundColor Green
    [pscustomobject]@{ FilesVerified = (Get-Content $sumsFile).Count; AclRuleLines = $aclLineCount }
}
catch {
    Write-Alert $_.Exception.Message
    exit 1
}
finally {
    if ($scratchDir -and (Test-Path $scratchDir)) { Remove-Item $scratchDir -Recurse -Force -ErrorAction SilentlyContinue }
}
