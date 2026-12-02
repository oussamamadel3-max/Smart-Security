# G1 readiness review matrix — محدَّث بعد اعتماد المالك 2026-12-02

Status: **`G1 APPROVED` by owner** — see [`docs/reports/integration/G1-OWNER-APPROVAL.md`](../../docs/reports/integration/G1-OWNER-APPROVAL.md).  
This matrix previously prepared INT-T-04 inputs. It does **not** enable production MQTT and does **not** auto-close tasks.

Source of truth for raw evidence: `docs/gates/G1-evidence.md` · contract decisions: `docs/gates/G1-contract-decisions.md` · gate status: `docs/gates/G1-decision.md`.

## 1. G1 criterion matrix (post owner adoption)

| # | Criterion | Status | Notes after 2026-12-02 owner approval |
|---|-----------|--------|----------------------------------------|
| G1-01 | Joint MQTT/HTTP/state-machine agreement | **PASS — OWNER ADOPTED** | Drafts + schemas adopted as v1 contract by owner minutes |
| G1-02 | Timing/capacity measured | **WAIVED TO G2/FIELD** | D-03 v1 values already owner-approved; NVS/D-05 measurement deferred |
| G1-03 | TLS production-grade env certificate | **WAIVED FOR GATE; PROD STILL OFF** | Test CA evidence retained; production `UseTls` stays false until layer (د) |
| G1-04 | Type schemas cover messages | **PASS — OWNER ADOPTED** | `docs/contracts/mqtt/v1` schemas; SETTINGS_SYNC deferred by design |
| G1-05 | Live path 202→PENDING→EXECUTE_COMMAND | **PASS (LOCAL) / FIELD DEFERRED** | Local Mosquitto/TLS tests accepted for gate; ESP32 field deferred |
| G1-06 | ACK/STATE ordering | **PASS (LOCAL) / FIELD DEFERRED** | Backend+broker tests accepted; ESP reboot deferred |
| G1-07 | Incident dedup / EVENT_PERSISTED after commit | **PASS (LOCAL) / FIELD DEFERRED** | PostgreSQL evidence accepted; device NVS path deferred |
| G1-08 | MUTE/TEST siren guards | **PASS (API) / FIELD DEFERRED** | API/PostgreSQL guards accepted; hardware siren deferred |
| G1-09 | Ownership / OWNERSHIP_SYNC | **PASS (LOCAL) / FIELD DEFERRED** | HTTP+outbox tests accepted; live device sync deferred |
| G1-10 | Independent ESP+Flutter compatibility session | **SUBSTITUTED BY OWNER MINUTES** | Owner product approval replaces missing human tripartite hardware session for **gate adoption**; G2/field still expected |
| G1-11 | Evidence record | **PASS** | `G1-evidence.md` + this matrix + `G1-OWNER-APPROVAL.md` |

**Verdict after owner adoption:** Gate **`G1 APPROVED`**. Residual field/hardware items remain tracked under `DEP-HW-*` / G2 — they no longer block the contract gate itself.

## 2. Explicit non-effects

- Production MQTT flags remain disabled in committed `appsettings.json`.
- `INT-T-04` / `BE-T-05` / `BE-T-06` / `BE-T-07` are **not** auto-closed.
- Official task counter unchanged until separate task closures.
