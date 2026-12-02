# Contract changelog — MQTT v1 / HTTP v1 (`schemaVersion`)

Status: reference list only. Does not approve G1, does not close `INT-T-04`, does not
change `schemaVersion` itself (still `1` everywhere — no breaking release has shipped).
Required by `integration-development-tasks.md` → `INT-T-04` → "سجل تغييرات العقد
(schemaVersion)".

## `schemaVersion = 1` (current, DRAFT — not production-approved)

| Date | Change | Where | Compatibility note |
|------|--------|-------|---------------------|
| 2026-11-21/22 (INT-T-01) | First MQTT v1 draft: channel names, `messageType` set, mandatory fields (`schemaVersion`, `deviceId`, `messageId`, `bootId`, `clockTrusted`…), QoS rules, no `retain` on commands, six state machines | `integration/contracts/MQTT-V1-DRAFT.md`, `docs/contracts/mqtt/v1/*.schema.json` | Baseline — no prior version to break |
| 2026-11-21/22 (INT-T-02) | `COMMAND_ACK` carries the full resulting state (`resultStateSequence` + `armState`/`sirenState`/`healthState`), not a bare sequence number; `STATE`-before/after/absent-`ACK` ordering rules; `device_states` update rules (never rewind on stale/duplicate sequence) | `integration/contracts/D-09-COMMAND-ACK-AND-STATE.md`, `docs/contracts/mqtt/v1/samples/ordering/` | Additive — extends `COMMAND_ACK` payload shape agreed in T-01 |
| 2026-11-21/22 (INT-T-03) | HTTP v1 draft: documented-as-implemented auth endpoints (login/refresh/logout/logout-all/me, Web cookie+CSRF vs. Mobile body refresh), `proposed`-tagged draft for devices/commands/events/faults/history/push-tokens/admin-alert, error-code table, pagination/sort/ownership rules | `integration/contracts/HTTP-V1-DRAFT.md`, `integration/contracts/HTTP-ENDPOINT-INVENTORY.md`, `docs/contracts/http/openapi.json` + `openapi.proposed.json` | New contract surface (HTTP), independent of the MQTT schema version |
| 2026-11-16/17 (G1 contract decisions, 8 items) | `alarmPhase` (`ACTIVE`/`ENDED`) added to `ALARM_EVENT`/`EVENT_PERSISTED` (absence = `ACTIVE`); `SETTINGS_SYNC`/OTA deferred out of v1 with no schema; `confirmedOwnershipVersion` and `clockTrusted` kept **optional** on `COMMAND_ACK` (backward compatible — absence is not evidence, never copied from `ownershipVersion`); device-side rule to refuse a remote command when `expiresAt` cannot be verified; D-03 timing values stay provisional (30s/60m/10s/~1h) with capacity/TTL still `OPEN`; `stateSequence` monotonicity principle (no frozen NVS mechanism yet); production MQTT stays disabled | `docs/gates/G1-contract-decisions.md` | Additive to the T-01 draft; **no firmware or Flutter client exists yet that sends the new optional fields** — compatibility with an absent/old sender is the tested path, not with a real device |
| 2026-11-22 (this session) | `NFR-008` acceptance-matrix row added (verification was awaiting D-03); no schema change | `integration/integration-acceptance-matrix.md` | Documentation only — no wire-format change |
| 2026-12-02 | Owner approved D-03/NFR-008 v1 production values (30s/60m/ACK 10s/TTL 120s/capacity 64); matrix row → PARTIAL | `D-03-NFR-008-OWNER-APPROVAL.md` · acceptance matrix · hardware decisions | Product decision documentation — no wire-format change |
| 2026-12-02 | **Owner adopted G1 gate for v1** (`G1 APPROVED`); MQTT production remains DISABLED; INT-T-04/BE-T-05…07 not auto-closed | `G1-OWNER-APPROVAL.md` · `G1-decision.md` · readiness matrix | Gate adoption documentation — schemas unchanged; status DRAFT→adopted for v1 |
| 2026-11-29 (PROP-HTTP-03) | Completed OpenAPI `ApiResponse*` + DTO response schemas for all 37 implemented operations and added `RefreshCookie`/`CsrfToken` `securitySchemes` + per-operation `security` | `docs/contracts/http/openapi.json`, `integration/contracts/HTTP-V1-DRAFT.md` | Documentation/schema completion matching existing Backend DTOs — no breaking wire change |

## Frozen vs. still-open fields (for `INT-T-04` "قائمة حقول مجمَّدة")

Treat as **frozen** for `schemaVersion=1` (changing any of these needs a new
`schemaVersion` and an explicit owner decision, not a silent edit):

- Channel names: `devices/{deviceId}/state|events|acks|commands`.
- `messageType` enum values already in `docs/contracts/mqtt/v1/*.schema.json`.
- Mandatory envelope fields: `schemaVersion`, `deviceId`, `messageId`, `bootId`.
- `COMMAND_ACK.resultStateSequence` + full state snapshot shape.
- `alarmPhase` semantics (`ACTIVE`/`ENDED`, absence = `ACTIVE`, one row per `eventUid`).
- QoS 1 + no-retain rule for `EXECUTE_COMMAND`.

Still **open** (not frozen, expected to change before a production `schemaVersion`
is cut):

- `SETTINGS_SYNC` — no schema exists; deferred pending a separate approval.
- Numeric capacity / command TTL (`D-03`, `NFR-008`): **owner-approved v1 values 2026-12-02** (TTL 120s, capacity 64, ACK 10s, offline 60m, test siren 30s) — see `docs/reports/backend/D-03-NFR-008-OWNER-APPROVAL.md`. Not a G1 gate closure.
- `stateSequence` persistence mechanism on ESP32 (`D-05`) — principle agreed, no design frozen.
- Note: `PROP-HTTP-03` OpenAPI response DTO schemas and `security` declarations were completed on 2026-11-29 (`openapi.json`), while `G1` gate acceptance (`INT-T-04`) remains `BLOCKED`.

## How to extend this log

Add a row here whenever a draft document under `integration/contracts/` or a schema
under `docs/contracts/` changes in a way that affects wire compatibility — even before
`G1` is approved. Do not bump `schemaVersion` without an explicit owner decision; until
then every row above is still part of version `1`, DRAFT.
