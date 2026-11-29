# Backup and restore — OPS-T-04 (local/dev drill)

Status: **SOFTWARE COMPLETE (LOCAL RUNTIME VALIDATED) — PRODUCTION SCHEDULING / STAGING HOST PENDING**.
This document is scoped to what was actually built and run in this repository. It is
not a claim that daily backups are running anywhere, and it is not a production
runbook for a host that does not exist yet (see `docs/gates/G0-G1-remaining-dependencies.md`
→ `DEP-OPS-03`).

## What exists

| Script | Purpose |
|--------|---------|
| `ops/scripts/Backup-Postgres.ps1` | `pg_dump` (custom format) via the running container's own binary → AES-256-CBC/PBKDF2 encryption with OpenSSL → SHA-256 **and HMAC-SHA256** sidecars + JSON manifest. Plaintext dump never touches disk outside the container for longer than the copy-then-encrypt step; ACL-restricted to the current user (`Protect-FileToOwnerOnly`) for that window, then deleted. |
| `ops/scripts/Restore-Postgres.ps1` | Verifies SHA-256 **and HMAC-SHA256** against their sidecars (refuses on either mismatch — see "Tamper detection" below), decrypts, restores into a **throwaway, isolated** `postgres:16-alpine` container (own name/port, no attachment to `smartsecurity_local` or `smartsecurity_stg`), verifies a marker table's row count, and measures elapsed wall time. The brief on-disk decrypted file is ACL-restricted to the current user. |
| `ops/scripts/Backup-BrokerConfig.ps1` / `Restore-BrokerConfig.ps1` | Same pattern for `mosquitto.conf`/`acl`/`passwd`/TLS CA+cert+key from `ops/mosquitto` and `ops/tls` (both gitignored — the stand-in "secure source" for this local drill): SHA-256 + HMAC-SHA256 sidecars, ACL-restricted staging files, byte-for-byte verification on restore. |
| `ops/scripts/lib/OpsCrypto.ps1` | Shared `Get-HmacSha256Hex` (in-process .NET `HMACSHA256`, never shells the key out to `openssl`/`argv`) and `Protect-FileToOwnerOnly` (best-effort NTFS ACL tightening for short-lived plaintext). |
| `ops/scripts/lib/OpsAlert.ps1` | Shared `Send-OpsAlert`: POSTs a JSON alert to a real local HTTP channel (retries 3× before giving up), falls back to a local undelivered-alert log if nothing is listening. Shared with OPS-T-05. |
| `ops/scripts/Test-OpsT04.ps1` | End-to-end drill, see "Measured drill results". |
| `ops/scripts/schedule/` | Deployable (not installed) cron/systemd/Task-Scheduler configs for a future Ops host — see that folder's `README.md`. |

## Tamper detection (added in the final gap-closure round)

This OpenSSL build's `enc` subcommand does not support AEAD ciphers
(`-aes-256-gcm` → `"AEAD ciphers not supported"`), so backups stay on
AES-256-CBC, which provides **no integrity guarantee by itself**. Demonstrated
directly in this round: flipping one byte of a ciphertext file and decrypting
it with `openssl enc -d` **exited 0** while silently producing corrupted
plaintext — a bare SHA-256 sidecar only protects against *accidental*
corruption, because an attacker able to modify the `.enc` file can just
recompute a matching SHA-256 (it needs no secret) and replace that sidecar
too. The fix: an **HMAC-SHA256 keyed with the backup passphrase** is now
written alongside the SHA-256 sidecar for every backup; forging a matching
HMAC requires the passphrase, which an attacker who only has filesystem
access to the backup does not have. `Test-OpsT04.ps1` proves this precisely:
it tampers a copy's ciphertext, **forges a matching SHA-256** (the attacker's
capability), leaves the original HMAC sidecar in place, and confirms
`Restore-Postgres.ps1` still refuses the restore with `TAMPER DETECTED`.

The HMAC key is used in-process via .NET (`lib/OpsCrypto.ps1`), not passed to
any external command line — `openssl dgst -hmac <key>` / `openssl mac
-macopt key:<value>` both expose the key as a visible process argument,
unlike `openssl enc -pass env:VAR`.

## Secrets handling

- `BACKUP_ENCRYPTION_PASSWORD` is read from `ops/.env` (gitignored) for this local drill
  only. **Production must source this from the environment's own secret manager**, the
  same policy already set for `Auth__Jwt__SigningKey` and `MQTT_SRV_PASSWORD` in
  `ops/docs/SECRETS-AND-JWT.md`. Nothing in these scripts writes a secret into Git, a
  container image, the database backup itself, or any command-line argument.
- The encrypted `.dump.enc` file never contains the broker/ACL/TLS credentials — those
  travel in a separate encrypted archive.
- `ops/backups/`, `ops/backups-restore-scratch/`, and `ops/monitoring/` are gitignored;
  nothing produced by these scripts is committed.

## Measured drill results (this repository, 2026-11-22, local Docker Desktop)

Two consecutive full runs of the extended `Test-OpsT04.ps1` after the gap-closure
round, both **10/10 steps passing**:

| Step | Run 1 | Run 2 |
|------|-------|-------|
| Encrypted PostgreSQL backup | PASS, 2.0–2.3s | PASS, 2.0s |
| Backup has HMAC sidecar | PASS | PASS |
| Restore-into-isolated-container + verification ("RTO drill") | 15.6s | 14.2s |
| **Tamper detected and restore refused** (forged SHA-256, intact HMAC) | PASS | PASS |
| Marker-row cleanup | PASS | PASS |
| Broker config backup + restore + byte-for-byte verify | PASS | PASS |
| Backup-failure alert **delivered to the local alert channel** (not just printed) | PASS | PASS |

These numbers are **not** the production RTO/RPO. They measure only: dump a near-empty
dev database → encrypt → decrypt → restore into a fresh container → verify. The
target RTO ≤ 4 hours and RPO ≤ 24 hours from `ops-development-tasks.md` T-04 refer to a
real production dataset size and a real incident (host loss, not a script invocation),
and cannot be validated without a staging/production host and a representative dataset
(`DEP-OPS-03`).

## What is still open (not software-closeable here)

- **Scheduling activation.** `ops/scripts/schedule/` now has deployable cron/systemd/
  Task-Scheduler configs (see that folder), but nothing is registered anywhere — there
  is still no host to schedule against (`DEP-OPS-04` in `G0-G1-remaining-dependencies.md`).
  Deliberately not registered as a real recurring task on this development machine
  either: it is not the Ops host these backups protect.
- **Alert routing to a real on-call tool.** `Send-OpsAlert` now delivers to a real HTTP
  channel and is proven to do so (see `Test-OpsT04.ps1`/`Test-OpsT05.ps1`); pointing it
  at an actual paging tool instead of the local test receiver is a one-line
  `-ReceiverUrl` change once such a tool exists.
- **Production-scale RTO/RPO measurement.** Requires `DEP-OPS-03` and a representative
  dataset size — cannot be fabricated here.
- **Periodic restore-drill review schedule.** Operational calendar item for the owner
  once a host exists, not a software artifact.

## How to re-run the drill

```powershell
cd ops
docker compose --env-file .env up -d
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Test-OpsT04.ps1
```

Safe to re-run at any time: it only touches its own `ops_backup_drill` marker table
(created and dropped by the drill itself) in the dev database, and only ever starts/
stops its own throwaway `smartsecurity-opst04-restore` / `smartsecurity-opst04-tamper-test`
containers and its own local alert receiver on port 8799.
