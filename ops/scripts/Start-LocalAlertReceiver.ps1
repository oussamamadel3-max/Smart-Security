# Local test alert channel for OPS-T-04 / OPS-T-05. A real HTTP listener on
# loopback only - proves alerts are actually DELIVERED over a network channel,
# not just printed to a console. Intended for local drills, not production
# alert routing (a real deployment would point Send-OpsAlert at a real
# webhook/on-call tool instead of this receiver).
[CmdletBinding()]
param(
    [int]$Port = 8799,
    [int]$DurationSeconds = 60,
    [string]$StopFile
)

$ErrorActionPreference = "Stop"
$opsRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$monitoringDir = Join-Path $opsRoot "monitoring"
New-Item -ItemType Directory -Force -Path $monitoringDir | Out-Null
$outFile = Join-Path $monitoringDir "alerts-received.jsonl"

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
$listener.Start()
Write-Host "Local alert receiver listening on http://127.0.0.1:$Port/ for ${DurationSeconds}s"

$deadline = (Get-Date).AddSeconds($DurationSeconds)
$received = 0
# Exactly one outstanding accept at a time - re-issuing GetContextAsync() every
# poll tick (instead of only after the previous one completes) let requests
# race against abandoned Task objects and silently miss them.
$pending = $listener.GetContextAsync()
try {
    while ((Get-Date) -lt $deadline) {
        if ($StopFile -and (Test-Path $StopFile)) {
            Write-Host "Stop file detected - shutting down early"
            break
        }
        if ($pending.Wait([TimeSpan]::FromMilliseconds(500))) {
            $ctx = $pending.Result
            $pending = $listener.GetContextAsync()
            try {
                $reader = New-Object System.IO.StreamReader($ctx.Request.InputStream)
                $body = $reader.ReadToEnd()
                $reader.Close()

                $record = [ordered]@{
                    receivedAtUtc = (Get-Date).ToUniversalTime().ToString("o")
                    remoteAddress = $ctx.Request.RemoteEndPoint.Address.ToString()
                    body          = $body
                }
                ($record | ConvertTo-Json -Compress) | Add-Content -Path $outFile -Encoding utf8
                $received++
                Write-Host "received alert #$received : $body"

                $respBytes = [System.Text.Encoding]::UTF8.GetBytes("ok")
                $ctx.Response.StatusCode = 200
                # Force connection close per response. Without this, a client
                # that sends several alerts in quick succession from the same
                # process can reuse a pooled keep-alive connection that this
                # single-pending-accept receiver has already moved past,
                # which surfaces to the client as "Unable to connect" on the
                # second+ request even though the receiver is still up.
                $ctx.Response.KeepAlive = $false
                $ctx.Response.ContentLength64 = $respBytes.Length
                $ctx.Response.OutputStream.Write($respBytes, 0, $respBytes.Length)
                $ctx.Response.OutputStream.Close()
            }
            catch {
                Write-Host "receiver error handling request: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
    }
}
finally {
    $listener.Stop()
    $listener.Close()
}

Write-Host "Local alert receiver stopped. Total alerts received: $received"
[pscustomobject]@{ ReceivedCount = $received; OutFile = $outFile }
