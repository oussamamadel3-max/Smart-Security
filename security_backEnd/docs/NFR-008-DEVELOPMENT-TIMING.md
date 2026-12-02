# NFR-008 / D-03 — توقيت وسعة v1 (BE-T-13)

Status: **`OWNER APPROVED — D-03 / NFR-008 V1 PRODUCTION VALUES`** (2026-12-02)  
مرجع الاعتماد: [`../../docs/reports/backend/D-03-NFR-008-OWNER-APPROVAL.md`](../../docs/reports/backend/D-03-NFR-008-OWNER-APPROVAL.md)

| Knob | قيمة v1 المعتمدة | مصدر الربط |
|------|------------------|------------|
| Command ACK timeout | `CommandTimeoutSeconds` = **10** | `ApprovedDeviceSettings` ← تسجيل الجهاز عبر `NfrTimingValues` |
| Heartbeat / offline | `HeartbeatTimeoutSeconds` = **3600** |同上 |
| Test siren duration | `TestDurationMs` = **30000** |同上 |
| Command TTL | **120** ثانية | يجب أن يطابق طلب التسجيل (`UNAPPROVED_COMMAND_TTL` إن خالف) |
| Event buffer capacity | **64** | يجب أن يطابق طلب التسجيل (`UNAPPROVED_EVENT_BUFFER_CAPACITY` إن خالف) |

## قواعد التنفيذ

- **ACK Timeout ≠ Command TTL** — مهلة التأكيد 10ث؛ صلاحية الأمر 120ث.
- قسم `NfrTiming` في `API/appsettings.json` الملتزم **فارغ**؛ يمكن تجاوز القيم عبر بيئة/User Secrets فقط بأرقام موجبة.
- `NfrTimingValues` يحلّ القيم الفعلية (خيارات ثم ثوابت معتمدة).
- لا تُقبل عند التسجيل سعة/TTL غير مطابقة للقيمة المعتمدة لـ v1.

## أوامر التحقق

```powershell
cd security_backEnd
dotnet test Application.Tests/Application.Tests.csproj --filter "FullyQualifiedName~NfrTiming|FullyQualifiedName~DeviceConnectivity"
dotnet test API.IntegrationTests/API.IntegrationTests.csproj --filter "FullyQualifiedName~DeviceRegistrationHttpTests|FullyQualifiedName~MarkTimedOut_Uses_Approved|FullyQualifiedName~Offline_Device|FullyQualifiedName~Expired_Command|FullyQualifiedName~TimedOut_Blocks"
```
