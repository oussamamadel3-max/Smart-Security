# NFR-008 — development timing harness (BE-T-13)

Status: **SOFTWARE SCAFFOLD ONLY** — not production acceptance of `D-03`.

| Knob | Development reference | Production source |
|------|----------------------|-------------------|
| Command ACK timeout | `ApprovedDeviceSettings.CommandTimeoutSeconds` = 10 | Pending measured `D-03` |
| Heartbeat / offline | `ApprovedDeviceSettings.HeartbeatTimeoutSeconds` = 3600 | Pending measured `D-03` |
| Test siren duration | `ApprovedDeviceSettings.TestDurationMs` = 30000 | Pending measured `D-03` |
| Event buffer capacity | Per-device at registration only | Pending measured `D-03` |

Configuration section `NfrTiming` in `API/appsettings.json` is intentionally empty in Git.
Bind approved values via User Secrets / environment after owner sign-off — never as guessed production defaults.

Local proof commands:

```powershell
cd security_backEnd
dotnet test Application.Tests/Application.Tests.csproj --filter FullyQualifiedName~NfrTiming
dotnet test API.IntegrationTests/API.IntegrationTests.csproj --filter FullyQualifiedName~TimedOut
```