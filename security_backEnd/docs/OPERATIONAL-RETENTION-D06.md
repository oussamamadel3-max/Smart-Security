# Operational retention (BE-T-12) — D-06 alignment

Status: **SOFTWARE IMPLEMENTED** — default **disabled**; SRS one-month principle encoded as 30 days in `OperationalRetentionOptions` pending owner operational sign-off on D-06.

## Scope

- Purges **ended** `alarm_events` older than cutoff (with dependent `notifications` / `notification_deliveries`).
- Purges **terminal** `device_commands` and `command_status_history` and related `outbox_messages`.
- Purges aged `audit_logs` by `occurred_at`.
- **Never** deletes `devices`, `device_ownerships`, or user accounts (admin archive retains history per BR-019).

## Configuration (`appsettings.json`)

```json
"OperationalRetention": {
  "Enabled": false,
  "OperationalRetentionDays": 30,
  "PollIntervalHours": 24
}
```

Enable only on staging/ops hosts with explicit owner authorization — not for production until D-06 operational validation and backup alignment with `ops` T-04.