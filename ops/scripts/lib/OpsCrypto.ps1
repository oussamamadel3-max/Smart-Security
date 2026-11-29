# Shared crypto helpers for OPS-T-04. Dot-source this file.
#
# Why HMAC on top of the existing SHA-256 sidecar: this OpenSSL build's `enc`
# subcommand does not support AEAD ciphers ("AEAD ciphers not supported" for
# -aes-256-gcm), so backups stay on AES-256-CBC, which provides NO integrity
# guarantee by itself - a tampered ciphertext can decrypt "successfully"
# (exit 0) into silently corrupted plaintext if the tamper happens to leave
# valid PKCS7 padding. A bare SHA-256 sidecar only catches ACCIDENTAL
# corruption: an attacker who can modify the .enc file can just recompute a
# matching SHA-256, since it needs no secret. HMAC-SHA256 keyed with the same
# backup passphrase closes that gap - producing a valid HMAC requires the
# passphrase. The key is used in-process (.NET HMACSHA256) rather than passed
# to any external command line, because `openssl dgst -hmac <key>` /
# `openssl mac -macopt key:<value>` both expose the key as a process argument
# (visible to any other process that can list command lines) - unlike
# `openssl enc -pass env:VAR`, there is no env:/file: key-source option for
# dgst/mac in this OpenSSL build.

function Get-HmacSha256Hex {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Key
    )
    $keyBytes = [System.Text.Encoding]::UTF8.GetBytes($Key)
    $hmac = New-Object System.Security.Cryptography.HMACSHA256 -ArgumentList (, $keyBytes)
    try {
        $stream = [System.IO.File]::OpenRead($Path)
        try {
            $hash = $hmac.ComputeHash($stream)
        }
        finally {
            $stream.Close()
        }
    }
    finally {
        $hmac.Dispose()
    }
    return [System.BitConverter]::ToString($hash).Replace("-", "").ToLower()
}

function Protect-FileToOwnerOnly {
    # Best-effort NTFS ACL tightening for a decrypted file that must exist
    # briefly on disk (e.g. a restore scratch dump). Not fatal if icacls is
    # unavailable or the filesystem does not support ACL changes (e.g. a
    # non-NTFS mount) - the caller's unconditional delete afterward is the
    # real protection; this only narrows the exposure window.
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Path)
    try {
        # $env:USERNAME is not reliably inherited by every child-process
        # spawn path; ask Windows directly for "DOMAIN\User" instead.
        $currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
        if (-not $currentUser) { return $false }
        icacls $Path /inheritance:r | Out-Null
        icacls $Path /grant:r "${currentUser}:(F)" | Out-Null
        return $true
    }
    catch {
        return $false
    }
}
