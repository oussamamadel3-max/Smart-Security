# Deployable helper for a Windows Ops host - registers OPS-T-04 backup and
# OPS-T-05 monitoring as real Windows Scheduled Tasks.
#
# NOT executed by this repository or by any test in this session. This
# development machine is not the Ops host these backups protect; running
# this here would install a persistent recurring task against the wrong
# database on someone's personal workstation. Deploy this repo to the real
# host first (DEP-OPS-03), then run this script THERE, as an administrator,
# after reviewing -WhatIf output.
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$RepoOpsPath = "C:\smartsecurity\ops",
    [string]$AlertReceiverUrl = "https://REPLACE-WITH-REAL-ALERT-WEBHOOK"
)

Write-Host "This registers scheduled tasks on THIS machine. Re-run with -WhatIf first." -ForegroundColor Yellow

$backupAction = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -File `"$RepoOpsPath\scripts\Backup-Postgres.ps1`""
$backupTrigger = New-ScheduledTaskTrigger -Daily -At "02:30AM"
Register-ScheduledTask -TaskName "SmartSecurity-OPST04-Backup" -Action $backupAction -Trigger $backupTrigger -Description "OPS-T-04 daily encrypted backup" -WhatIf:$WhatIfPreference

$brokerBackupAction = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -File `"$RepoOpsPath\scripts\Backup-BrokerConfig.ps1`""
Register-ScheduledTask -TaskName "SmartSecurity-OPST04-BrokerBackup" -Action $brokerBackupAction -Trigger $backupTrigger -Description "OPS-T-04 daily broker/ACL/TLS config backup" -WhatIf:$WhatIfPreference

$monitorAction = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-NoProfile -File `"$RepoOpsPath\scripts\Invoke-OpsT05MonitorCycle.ps1`" -ReceiverUrl `"$AlertReceiverUrl`""
$monitorTrigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration ([TimeSpan]::MaxValue)
Register-ScheduledTask -TaskName "SmartSecurity-OPST05-Monitor" -Action $monitorAction -Trigger $monitorTrigger -Description "OPS-T-05 monitoring cycle every 5 minutes" -WhatIf:$WhatIfPreference
