# OPS-T-05 - one monitoring cycle: disk/memory/Postgres/Mosquitto/liveness
# observability, edge-triggered alerting (fires only on a state TRANSITION,
# both down->alert and recovered->alert, not every cycle), metrics history,
# and a regenerated static dashboard. Designed to be invoked repeatedly by a
# scheduler (see ops/scripts/schedule/) rather than run as a long daemon -
# the same operational pattern as Backup-Postgres.ps1.
[CmdletBinding()]
param(
    [string]$EnvFile,
    [string]$ReceiverUrl = "http://127.0.0.1:8799/alert",
    [double]$DiskWarnPercentFree = 10.0,
    [string]$StateFile,
    [string]$MetricsFile,
    [string]$DashboardFile
)

$ErrorActionPreference = "Stop"
$opsRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
if (-not $EnvFile) { $EnvFile = Join-Path $opsRoot ".env" }
$monitoringDir = Join-Path $opsRoot "monitoring"
New-Item -ItemType Directory -Force -Path $monitoringDir | Out-Null
if (-not $StateFile) { $StateFile = Join-Path $monitoringDir ".state.json" }
if (-not $MetricsFile) { $MetricsFile = Join-Path $monitoringDir "metrics.jsonl" }
if (-not $DashboardFile) { $DashboardFile = Join-Path $monitoringDir "dashboard.html" }

. (Join-Path $PSScriptRoot "lib\OpsAlert.ps1")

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

function Get-ContainerHealth {
    param([string]$Name)
    $status = docker inspect --format '{{.State.Health.Status}}' $Name 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $status) { return "absent" }
    return $status.Trim()
}

try {
    $envMap = Read-DotEnv $EnvFile

    # --- collect (read-only; no mutation of any container/volume) ---
    $pgHealth = Get-ContainerHealth "smartsecurity-postgres"
    $mqHealth = Get-ContainerHealth "smartsecurity-mosquitto"

    $mqTcpOk = $false
    try {
        $tcp = Test-NetConnection -ComputerName 127.0.0.1 -Port 1883 -WarningAction SilentlyContinue
        $mqTcpOk = [bool]$tcp.TcpTestSucceeded
    } catch { $mqTcpOk = $false }

    $pgSizeBytes = $null
    try {
        if ($pgHealth -eq "healthy") {
            $raw = docker exec smartsecurity-postgres psql -U $($envMap["POSTGRES_USER"]) -d $($envMap["POSTGRES_DB"]) -tA -c "SELECT pg_database_size(current_database());" 2>$null
            if ($LASTEXITCODE -eq 0 -and $raw -match '^\d+$') { $pgSizeBytes = [int64]$raw.Trim() }
        }
    } catch { $pgSizeBytes = $null }

    $driveLetter = (Split-Path -Qualifier $opsRoot).TrimEnd(":")
    $drive = Get-PSDrive -Name $driveLetter
    $diskFreePercent = [math]::Round(($drive.Free / ($drive.Free + $drive.Used)) * 100, 2)

    $memLines = docker stats --no-stream --format "{{.Name}}|{{.MemPerc}}" smartsecurity-postgres smartsecurity-mosquitto 2>$null
    $memByContainer = @{}
    foreach ($line in $memLines) {
        if ($line -match '^(?<name>[^|]+)\|(?<pct>[\d.]+)%$') {
            $memByContainer[$Matches.name] = [double]$Matches.pct
        }
    }

    $secretValues = @($envMap["POSTGRES_PASSWORD"], $envMap["MQTT_SRV_PASSWORD"], $envMap["MQTT_DEVA_PASSWORD"], $envMap["MQTT_DEVB_PASSWORD"]) |
        Where-Object { $_ -and $_.Trim() -ne "" }
    $pgLogs = cmd /c "docker logs smartsecurity-postgres 2>&1" | Out-String
    $mqLogs = cmd /c "docker logs smartsecurity-mosquitto 2>&1" | Out-String
    $secretsLeaked = $false
    foreach ($s in $secretValues) {
        if ($pgLogs.Contains($s) -or $mqLogs.Contains($s)) { $secretsLeaked = $true }
    }

    # --- derive boolean health per check for edge-triggered alerting ---
    $current = [ordered]@{
        postgres_health   = ($pgHealth -eq "healthy")
        mosquitto_health  = ($mqHealth -eq "healthy")
        mosquitto_tcp     = $mqTcpOk
        disk_free_ok      = ($diskFreePercent -ge $DiskWarnPercentFree)
        no_secrets_in_logs = (-not $secretsLeaked)
    }

    $previous = $null
    if (Test-Path $StateFile) {
        try { $previous = Get-Content $StateFile -Raw | ConvertFrom-Json } catch { $previous = $null }
    }

    foreach ($check in $current.Keys) {
        $prevVal = $null
        if ($previous -and ($previous.PSObject.Properties.Name -contains $check)) { $prevVal = [bool]$previous.$check }
        $curVal = [bool]$current[$check]

        if ($null -eq $prevVal) { continue } # cold start: no transition to alert on
        if ($prevVal -eq $curVal) { continue } # no change: edge-triggered, stay quiet

        if (-not $curVal) {
            Send-OpsAlert -Source "ops-t05-monitor" -Level "critical" -Event "${check}_down" -Detail "check '$check' transitioned healthy->unhealthy" -ReceiverUrl $ReceiverUrl | Out-Null
        } else {
            Send-OpsAlert -Source "ops-t05-monitor" -Level "info" -Event "${check}_recovered" -Detail "check '$check' transitioned unhealthy->healthy" -ReceiverUrl $ReceiverUrl | Out-Null
        }
    }

    ($current | ConvertTo-Json) | Set-Content -Path $StateFile -Encoding utf8

    $metricRow = [ordered]@{
        atUtc             = (Get-Date).ToUniversalTime().ToString("o")
        postgresHealth    = $pgHealth
        mosquittoHealth   = $mqHealth
        mosquittoTcpOk    = $mqTcpOk
        postgresSizeBytes = $pgSizeBytes
        diskFreePercent   = $diskFreePercent
        postgresMemPct    = $memByContainer["smartsecurity-postgres"]
        mosquittoMemPct   = $memByContainer["smartsecurity-mosquitto"]
        secretsOk         = (-not $secretsLeaked)
    }
    ($metricRow | ConvertTo-Json -Compress) | Add-Content -Path $MetricsFile -Encoding utf8

    # --- regenerate static dashboard (last 200 rows, no external deps) ---
    $allRows = Get-Content $MetricsFile | ForEach-Object { $_ | ConvertFrom-Json }
    $recent = $allRows | Select-Object -Last 200
    $badge = { param($ok) if ($ok) { '<span style="color:#1a7f37;font-weight:600">OK</span>' } else { '<span style="color:#c21807;font-weight:600">DOWN</span>' } }

    $rowsHtml = ($recent | Select-Object -Last 30 | Sort-Object atUtc -Descending | ForEach-Object {
        "<tr><td>$($_.atUtc)</td><td>$($_.postgresHealth)</td><td>$($_.mosquittoHealth)</td><td>$($_.mosquittoTcpOk)</td><td>$($_.diskFreePercent)%</td><td>$($_.postgresMemPct)%</td><td>$($_.mosquittoMemPct)%</td><td>$($_.secretsOk)</td></tr>"
    }) -join "`n"

    $sparkPoints = ($recent | ForEach-Object { [double]$_.diskFreePercent })
    $sparkSvg = ""
    if ($sparkPoints.Count -gt 1) {
        $w = 400; $h = 60; $max = 100; $min = 0
        $n = $sparkPoints.Count
        $pts = for ($i = 0; $i -lt $n; $i++) {
            $x = [math]::Round(($i / [math]::Max(1, $n - 1)) * $w, 1)
            $y = [math]::Round($h - (($sparkPoints[$i] - $min) / [math]::Max(1, ($max - $min)) * $h), 1)
            "$x,$y"
        }
        $sparkSvg = "<svg viewBox='0 0 $w $h' width='$w' height='$h'><polyline fill='none' stroke='#2563eb' stroke-width='2' points='$($pts -join ' ')' /></svg>"
    }

    $latest = $recent | Select-Object -Last 1
    $html = @"
<!doctype html>
<html><head><meta charset="utf-8"><title>OPS-T-05 local monitoring dashboard</title>
<style>
body{font-family:Segoe UI,Arial,sans-serif;background:#0b0f14;color:#e5e7eb;padding:24px}
table{border-collapse:collapse;width:100%;font-size:13px}
td,th{border:1px solid #2a2f36;padding:4px 8px;text-align:left}
th{background:#1a1f26}
h1{font-size:18px}
.badge-row span{margin-right:16px}
.note{color:#9ca3af;font-size:12px;margin-top:12px}
</style></head>
<body>
<h1>OPS-T-05 - local monitoring dashboard (regenerated each cycle, not a live push UI)</h1>
<div class="badge-row">
  PostgreSQL: $(& $badge ($latest.postgresHealth -eq "healthy")) &nbsp;
  Mosquitto: $(& $badge ($latest.mosquittoHealth -eq "healthy")) &nbsp;
  Mosquitto TCP: $(& $badge $latest.mosquittoTcpOk) &nbsp;
  Disk free: $($latest.diskFreePercent)% &nbsp;
  Secrets-in-logs check: $(& $badge $latest.secretsOk)
</div>
<p>Disk free % history (most recent $($sparkPoints.Count) cycles):</p>
$sparkSvg
<h2>Last 30 cycles</h2>
<table>
<tr><th>Time (UTC)</th><th>Postgres</th><th>Mosquitto</th><th>Mosquitto TCP</th><th>Disk free</th><th>PG mem</th><th>MQ mem</th><th>Secrets OK</th></tr>
$rowsHtml
</table>
<p class="note">Generated $((Get-Date).ToUniversalTime().ToString("o")) by Invoke-OpsT05MonitorCycle.ps1. No secret values are ever written to this file or to metrics.jsonl. Outbox/FCM backlog metrics are intentionally absent - see OBSERVABILITY-AND-CORRELATION-ID.md (BLOCKED BY DEPENDENCY, workers not implemented).</p>
</body></html>
"@
    $html | Set-Content -Path $DashboardFile -Encoding utf8

    Write-Host "OPS-T-05 cycle OK: pg=$pgHealth mq=$mqHealth mqTcp=$mqTcpOk disk=$diskFreePercent% secretsOk=$(-not $secretsLeaked)"
    exit 0
}
catch {
    Send-OpsAlert -Source "ops-t05-monitor" -Level "critical" -Event "monitor_crashed" -Detail $_.Exception.Message -ReceiverUrl $ReceiverUrl | Out-Null
    Write-Host "MONITOR CYCLE FAILED: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
