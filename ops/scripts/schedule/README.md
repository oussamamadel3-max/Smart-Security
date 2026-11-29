# Deployable schedules (NOT installed anywhere by this repo)

These files are configuration to deploy on a future staging/production host —
they are **not** registered with any scheduler on this development machine, and
nothing in this repository installs them automatically. The host itself
(`DEP-OPS-03`) does not exist yet; until it does, "schedulable" is as far as
OPS-T-04/OPS-T-05 can go without external validation.

| File | For | Target scheduler |
|------|-----|-------------------|
| `opst04-backup.cron` | `Backup-Postgres.ps1` + `Backup-BrokerConfig.ps1`, daily | Linux cron (if the host runs the API under Linux/containers with PowerShell Core installed) |
| `opst04-backup.timer` + `opst04-backup.service` | same, as a systemd timer | Linux systemd host |
| `opst05-monitor.cron` / `.timer` + `.service` | `Invoke-OpsT05MonitorCycle.ps1`, every 5 minutes | same as above |
| `Register-WindowsScheduledTasks.ps1` | both, as Windows Task Scheduler entries | a Windows host — **script only, not executed by anything in this repo** |

## Why not just register a real Windows Scheduled Task on this dev machine

This machine is a developer workstation, not the Ops host these backups are
meant to protect. Installing a persistent recurring task here would outlive
this session, run against a database that is not the one that needs
protecting, and is the kind of standing system change this project's
operating rules ask to confirm explicitly rather than do silently. The
scripts and configs are ready to deploy; actually registering them is an
action for whoever provisions the real host (`DEP-OPS-03` for backups,
tracked the same way monitoring scheduling would be).

## Secrets

None of these files contain a passphrase or credential. They reference
`BACKUP_ENCRYPTION_PASSWORD` / `.env` by path only; the receiving host must
provide its own secret via its own secret manager, per `SECRETS-AND-JWT.md`.
