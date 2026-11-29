# Observability and correlation ID — OPS-T-05

Status: **SOFTWARE COMPLETE for continuous monitoring, dashboard, and tested
alert delivery within Ops scope (no external monitoring stack required) — the
correlation-ID PROPAGATION itself is Backend application code and is recorded
here as a PROPOSAL, not implemented, per `AGENTS.md`'s rule that cross-project
code changes outside the assigned project must be documented as a gap/proposal
rather than auto-implemented.**

## Continuous monitoring, dashboard, and alerting (added in the final gap-closure round)

The first pass only ran checks on demand. This round adds the parts the T-05
card explicitly asked for: periodic collection (not just manual runs), a status
dashboard, and alerts that are actually delivered and testable, not just
printed.

| Piece | What it is | File |
|-------|------------|------|
| Monitoring cycle | One collection pass: container health, disk free %, Postgres size, Mosquitto TCP reachability, secrets-in-logs — appends to a metrics history file and regenerates a static dashboard. Designed to be invoked repeatedly by a scheduler (same pattern as the backup scripts), not run as a long-lived daemon. | `ops/scripts/Invoke-OpsT05MonitorCycle.ps1` |
| Metrics history | Append-only JSON-lines, one row per cycle | `ops/monitoring/metrics.jsonl` (gitignored) |
| Dashboard | Self-contained static HTML (current status badges, a disk-free sparkline, last 30 cycles) regenerated every cycle — no Grafana/Prometheus, no server process, just a file to open in a browser | `ops/monitoring/dashboard.html` (gitignored, regenerated) |
| Edge-triggered alerting | Alerts fire only on a state **transition** (healthy→unhealthy or unhealthy→healthy), not every cycle — avoids alert spam while still catching both failure and recovery | `Invoke-OpsT05MonitorCycle.ps1` + `ops/monitoring/.state.json` |
| Real alert delivery | `Send-OpsAlert` (shared with OPS-T-04) POSTs to a real local HTTP receiver instead of only printing to a console | `ops/scripts/lib/OpsAlert.ps1`, `ops/scripts/Start-LocalAlertReceiver.ps1` |
| Deployable schedule | Cron/systemd-timer/Task-Scheduler configs for a future Ops host — not installed anywhere | `ops/scripts/schedule/` |

### Point-in-time checks (first pass, still run as part of the same drill)

| Signal | How it is observed |
|--------|---------------------|
| PostgreSQL liveness | Docker `HEALTHCHECK` (`pg_isready`) |
| PostgreSQL disk usage | `pg_size_pretty(pg_database_size(...))` via `psql` |
| Mosquitto liveness | Docker `HEALTHCHECK` (authenticated publish probe) |
| Mosquitto reachability | Direct TCP probe on 1883, independent of the Docker healthcheck |
| API liveness vs. readiness | `/health/live` (process) vs. `/health/ready` (DbContext) — already distinct since OPS-T-03 |
| Secrets-in-logs | Scans live `docker logs` output for the exact local secret values from `ops/.env`; never prints the values themselves |

This matches the T-05 card's "لا يُعد نجاح probe الخاصة بـAPI دليلاً على استمرار
الإنذار المحلي أو صحة سلسلة ACK/FCM" rule: each signal above is reported
independently, and none of them claims to prove the local alarm path, MQTT delivery,
or FCM delivery are healthy — those are different projects' concerns (`security_esp`,
`security_backEnd`, `security_mobile`/`admin_web`). The real host-disk-space finding
from this session (the dev machine's `C:` drive was observed at ~6% free during these
drills — a genuine live reading, not seeded) is itself proof the disk check means
something: it correctly reports `disk_free_ok = false` against the default 10%
threshold on this machine.

### Measured drill results (this repository, 2026-11-22)

Two consecutive full runs of the extended `Test-OpsT05.ps1`, both **13/13 steps
passing**: point-in-time checks, steady-state (2 healthy cycles → 0 false alerts),
`docker stop smartsecurity-mosquitto` → both `mosquitto_health_down` and
`mosquitto_tcp_down` alerts **delivered** to the local receiver, `docker start` →
both `_recovered` alerts **delivered**, metrics history persisted, dashboard
regenerated. The dev stack is left healthy and running at the end of every run.

A real bug was found and fixed while building this: `HttpListener`'s response
defaults to `KeepAlive = true`, and a client sending several alerts back-to-back
from the same process could get `"Unable to connect to the remote server"` on the
second+ POST even though the receiver was still listening, because this
receiver only keeps one accept pending at a time and the client's connection
pool tried to reuse a connection the receiver had already moved past. Fix:
`$ctx.Response.KeepAlive = $false` on every response, forcing a fresh connection
per alert (`ops/scripts/Start-LocalAlertReceiver.ps1`).

## Outbox / notification backlog metrics — explicitly NOT implemented

The T-05 card conditions this on "بعد وجود العمال فعلياً" (once the workers actually
exist). `security_backEnd`'s MQTT outbound/outbox workers and FCM delivery worker are
not in a production-closed state (`BE-T-05` not started as a closed command path,
`BE-T-09` closed only behind Fake FCM — see `system-progress.md`). Fabricating a
backlog metric against a worker that production does not run would misrepresent the
system. **Status: `BLOCKED BY DEPENDENCY` on Backend `BE-T-05`/live FCM, not a gap in
this Ops task.**

## Correlation ID — proposed convention (NOT implemented; Backend-owned to build)

This is written here because T-05 asks Ops to define "معيار correlation id عبر
المسارات" (a cross-path correlation ID *standard*), which is a convention Ops can
propose without writing Backend code. Implementing it is explicitly out of this
task's scope — it would mean editing `security_backEnd` middleware/logging outside
an approved Backend task card, which `AGENTS.md` reserves for a Backend task.

**Proposed convention** (for a future Backend task to adopt):

1. Every MQTT message already carries `messageId` and `deviceId` (MQTT v1 draft,
   `INT-T-01`). Use `messageId` as the correlation key for anything that starts at
   the device.
2. Every HTTP command already returns/consumes an `IdempotencyKey` for
   `POST .../commands` (`INT-T-03`, `D-09`). Use that same key to correlate the HTTP
   request → Outbox row → `EXECUTE_COMMAND` publish → `COMMAND_ACK` chain.
3. Structured log entries (Backend `ILogger` scopes) should include `deviceId` and
   either `messageId` or `IdempotencyKey` as named properties, never as part of a
   formatted string, so a log backend can filter by them without regex.
4. **Never** log `Auth__Jwt__SigningKey`, refresh-token values, MQTT passwords, or
   FCM server keys as part of any correlation-scoped log line. This is the same rule
   `Test-SecretsHygiene.ps1` already enforces for committed config; a future Backend
   task should add an equivalent runtime log-scrubbing test.
5. No new header or field is required on the wire — `messageId`/`IdempotencyKey`
   already exist in the approved drafts. This proposal only asks Backend to *use*
   them consistently in its own log scopes.

Adopting this is tracked as a documented gap for a Backend task, not auto-implemented
here. See the cross-project gap list in
`docs/reports/software-completion/OPS-INT-SOFTWARE-COMPLETION-PLAN.md`.

## How to re-run

```powershell
cd ops
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Test-OpsT05.ps1
```

Deliberately stops and restarts `smartsecurity-mosquitto` as its negative test
(proving failure detection), and always restarts it before finishing — never
leaves the dev stack down. Starts and stops its own local alert receiver on
port 8799. Does not touch `smartsecurity-postgres` or any volume.

## What remains open after this round

- **Outbox/notification backlog metrics** — still `BLOCKED BY DEPENDENCY` (workers not
  implemented in `security_backEnd`); unchanged by this round.
- **Correlation-ID propagation in Backend code** — still a documented proposal only
  (see above); implementing it is a Backend task, out of this task's scope.
- **Routing alerts to a real paging tool** — the delivery mechanism is proven against
  this repo's local test receiver; pointing `-ReceiverUrl` at a real webhook/on-call
  tool is a one-line change once such a tool is chosen, not a code change.
