# G1 readiness review matrix — `INT-T-04` working paper

Status: **SOFTWARE/DOCUMENTATION PREPARATION — NOT a G1 approval, NOT a tripartite
sign-off, NOT a task closure.** `INT-T-04` card requires three things: (1) a joint
ESP + Backend + Flutter review with internal sign-off, (2) contract-compatibility
tests, (3) a `schemaVersion` changelog. This paper assembles (1)'s inputs and
delivers (2) and (3); it does not substitute for the review itself, which needs a
real ESP firmware and a real Flutter client exercising the frozen contract — neither
exists yet (`G1-10` below). **`G1` stays `BLOCKED`. This file does not change that.**

Source of truth for raw evidence: `docs/gates/G1-evidence.md` (full command transcripts
and dates) and `docs/gates/G1-contract-decisions.md` (the eight approved decisions).
This matrix re-derives nothing; it indexes and does not override that record on conflict.

## 1. G1 criterion matrix

| # | Criterion | Status (per `G1-evidence.md`) | Implementation evidence | Test evidence | What specifically is still missing | Who must sign off |
|---|-----------|-------------------------------|--------------------------|----------------|--------------------------------------|---------------------|
| G1-01 | Joint MQTT/HTTP/state-machine agreement, no open end-of-event or `SETTINGS_SYNC` conflicts | **BLOCKED** | `MQTT-V1-DRAFT.md`, `HTTP-V1-DRAFT.md`, `state-machines.md` | Schema 45/45 (re-run this session) | No three-way sign-off recorded | ESP + Backend + Flutter reps |
| G1-02 | Timing/capacity values measured, not just coded | **BLOCKED** | `ApprovedDeviceSettings` constants | n/a (cannot test a measurement that wasn't taken) | `D-03`/`D-05`/`NFR-008` still `OPEN`; no hardware measurement | ESP + Backend |
| G1-03 | TLS production-grade, trusted environment certificate | **BLOCKED** | `MqttServerCertificateCheck`, `ops/tls/` | `LiveMqttTlsReliabilityTests` 8/8 (test CA only) | Production `UseTls` stays `false`; no approved environment certificate (`DEP-OPS-01` layer د) | Ops + Security |
| G1-04 | Type schemas cover all messages without ambiguity | **BLOCKED** | `docs/contracts/mqtt/v1/*.schema.json` | 45/45 (re-run this session) | No end-of-event `messageType`, no `SETTINGS_SYNC` schema (deferred by design) | Integration + Backend |
| G1-05 | Live path proves `202`→`PENDING`→`EXECUTE_COMMAND` QoS1/no-retain, outbox retry, expired-command non-publish | **BLOCKED** | `OutboxDispatchService`, `MqttNetLivePublisher` (disabled in prod) | `LiveMqttInboundIntegrationTests` 7/7, `LiveMqttTlsReliabilityTests` 8/8 (dated evidence) | No ESP32; production publisher stays `NoOp` | Backend + ESP |
| G1-06 | ACK/STATE ordering, duplicate/stale rejection, resubscribe after broker restart | **BLOCKED** | `DeviceInboundTelemetryService` | Ordering tests in `LiveMqttInboundIntegrationTests` (dated evidence) | Proven against broker persistence, not ESP32 reboot | Backend + ESP |
| G1-07 | Incident dedup, `EVENT_PERSISTED.stored=true` only after commit, no local delete before ack | **BLOCKED** | `AlarmEventIngestService` | `AlarmEventIngestTests` (dated evidence) | DB-outage-in-front-of-a-real-device and device-side no-delete-before-ack not provable without hardware | Backend + ESP |
| G1-08 | MUTE/TEST siren guard rules | **BLOCKED** | `Mute_Requires_Matching_Current_Alarm_Uid`, `TestSiren_Rejected_During_Alarm` | Passing on API/PostgreSQL (dated evidence) | Siren execution on real ESP32 not tested | ESP |
| G1-09 | Ownership PENDING/transfer/ACL isolation, `OWNERSHIP_SYNC` | **BLOCKED** | `DeviceOwnershipHttpTests`, `OwnershipTransferHttpTests` | 7 + 11 passing (dated evidence) | `OWNERSHIP_SYNC` outbound to a broker not re-run this round | Backend |
| G1-10 | Independent ESP + Flutter compatibility test against the frozen contract | **BLOCKED** | — | — | **No ESP representative, no Flutter representative ran a compatibility test.** This is the core gap this session cannot close: it requires ESP firmware and a Flutter client built against the draft, which do not exist. | ESP + Flutter (human reviewers) |
| G1-11 | Evidence record itself (commands, environment, results, no secrets) | **PASS** | `docs/gates/G1-evidence.md` | — | None — this criterion is about record-keeping, not the other 10 | Integration (self-certifying) |

**Verdict: 1/11 criteria PASS (G1-11, record-keeping only); 10/11 BLOCKED.** This
session changed none of these verdicts — see §3 for what it actually added.

## 2. Fresh contract-compatibility regression

### 2a. Original prep session (2026-11-22)

```text
dotnet test Application.Tests/Application.Tests.csproj --filter FullyQualifiedName~MqttDraftV1SchemaTests
# Passed: 45, Failed: 0, Skipped: 0

dotnet test Application.Tests/Application.Tests.csproj --filter "FullyQualifiedName~HttpOpenApiDraftTests|FullyQualifiedName~OwnerDeviceCommandAcceptanceRulesTests|FullyQualifiedName~OwnerDeviceCommandRulesTests"
# Passed: 33, Failed: 0, Skipped: 0

(security_mobile) flutter test test/features/devices/device_command_entity_test.dart test/features/devices/command_poll_policy_test.dart
# All tests passed! (5)

(admin_web) flutter test test/features/devices/device_detail_command_guards_test.dart
# All tests passed! (6)
```

### 2b. Owner-authorized re-run (2026-12-02) — START TASK: INT-T-04

Combined Backend filter (same four FQNs) + Flutter client guards re-executed. **Does not
change any G1-01…G1-10 verdict above.**

```text
dotnet test Application.Tests/Application.Tests.csproj --filter "FullyQualifiedName~MqttDraftV1SchemaTests|FullyQualifiedName~HttpOpenApiDraftTests|FullyQualifiedName~OwnerDeviceCommandAcceptanceRulesTests|FullyQualifiedName~OwnerDeviceCommandRulesTests"
# Passed: 79, Failed: 0, Skipped: 0

(security_mobile) flutter test test/features/devices/device_command_entity_test.dart test/features/devices/command_poll_policy_test.dart
# All tests passed! (5)

(admin_web) flutter test test/features/devices/device_detail_command_guards_test.dart
# All tests passed! (6)
```

These are unit/in-memory tests against the drafted contract shapes and the client-side
command guards. They do **not** exercise a live broker, a real ESP32, or a real
Flutter build against a device — that gap is G1-10 above and is unchanged.

## 3. What this session added to `INT-T-04` (software-only, does not close the task)

1. This matrix — a single index from each G1 criterion to its evidence, so a future
   tripartite review has one table to work from instead of re-reading all of
   `G1-evidence.md`.
2. `integration/contracts/CONTRACT-CHANGELOG.md` — the `schemaVersion` changelog and
   frozen-fields list the card asks for.
3. A fresh (same-session) regression run of every contract-compatibility test that
   does not require hardware, confirming no software drift since the dated runs in
   `G1-evidence.md`.

## 4. What is explicitly NOT done here

- No ESP or Flutter representative reviewed or signed anything — `G1-10` is unchanged
  and cannot be closed without them.
- No new MQTT/HTTP live-broker test was run (the dated results in `G1-evidence.md`
  stand; re-running the multi-minute live-broker suites was out of scope for this
  pass — they can be re-run on request).
- `G1` is not approved. `INT-T-04` is not closed. No counter changed.
