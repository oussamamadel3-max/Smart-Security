# Shared alert-delivery helper for OPS-T-04 / OPS-T-05.
# Dot-source this file, then call Send-OpsAlert. Never pass secret VALUES in
# -Detail; callers are responsible for keeping the message text secret-free.
# POSTs to a real local HTTP channel (see Start-LocalAlertReceiver.ps1) so an
# "alert" is an actual delivered network event, not just a console line.
# If nothing is listening, it still prints ALERT: and keeps a local
# undelivered-alert record, instead of losing the event silently.

function Send-OpsAlert {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Source,
        [Parameter(Mandatory = $true)][ValidateSet("info", "warning", "critical")][string]$Level,
        [Parameter(Mandatory = $true)][string]$Event,
        [Parameter(Mandatory = $true)][string]$Detail,
        [string]$ReceiverUrl = "http://127.0.0.1:8799/alert",
        [int]$TimeoutSeconds = 3,
        [int]$MaxAttempts = 3
    )

    $payload = [ordered]@{
        source     = $Source
        level      = $Level
        event      = $Event
        detail     = $Detail
        sentAtUtc  = (Get-Date).ToUniversalTime().ToString("o")
        host       = $env:COMPUTERNAME
    }
    $json = $payload | ConvertTo-Json -Compress

    # A single network attempt is not a reliable basis for an alerting path -
    # retry a few times before falling back to the local undelivered record.
    # (Observed transiently on Windows + Docker Desktop: a loopback POST can
    # time out for a beat right after a container stop/start churns the
    # Docker Desktop virtual network, even though the receiver is listening.)
    $delivered = $false
    for ($attempt = 1; $attempt -le $MaxAttempts -and -not $delivered; $attempt++) {
        try {
            $resp = Invoke-WebRequest -Uri $ReceiverUrl -Method Post -Body $json -ContentType "application/json" -TimeoutSec $TimeoutSeconds -UseBasicParsing
            if ($resp.StatusCode -eq 200) { $delivered = $true }
        }
        catch {
            if ($env:OPSALERT_DEBUG) { Write-Host "OPSALERT_DEBUG attempt $attempt/$MaxAttempts : $($_.Exception.GetType().FullName): $($_.Exception.Message)" -ForegroundColor Magenta }
            if ($attempt -lt $MaxAttempts) { Start-Sleep -Milliseconds 700 }
        }
    }

    if ($delivered) {
        Write-Host "ALERT-DELIVERED [$Level] $Source/$Event - $Detail" -ForegroundColor $(if ($Level -eq "critical") { "Red" } else { "Yellow" })
    }
    else {
        Write-Host "ALERT [$Level] $Source/$Event - $Detail (no receiver reachable at $ReceiverUrl - recorded locally)" -ForegroundColor Red
        $opsRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
        $monitoringDir = Join-Path $opsRoot "monitoring"
        New-Item -ItemType Directory -Force -Path $monitoringDir | Out-Null
        ($payload | ConvertTo-Json -Compress) | Add-Content -Path (Join-Path $monitoringDir "alerts-undelivered.jsonl") -Encoding utf8
    }

    return $delivered
}
