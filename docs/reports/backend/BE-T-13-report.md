# BE-T-13 — تقرير تنفيذ المهل والسعات (2026-12-02)

| الحقل | القيمة |
|--------|--------|
| المهمة | `BE-T-13` / `T-13` — المهل والسعات المعتمدة (`NFR-008`) |
| التفويض | المالك: «ابدا» بعد اعتماد D-03 النهائي لـ v1 |
| الحكم | **CLOSED** بموافقة `APPROVE TASK CLOSURE: BE-T-13` — انظر [`BE-T-13-CLOSURE-REPORT.md`](./BE-T-13-CLOSURE-REPORT.md) |
| G1 | **غير مغلقة** · بلا تفعيل MQTT إنتاجي |

---

## 1. القيم المعتمدة المربوطة

| بند | قيمة | ربط |
|-----|------|-----|
| اختبار صفارة | 30 ث | `ApprovedDeviceSettings.TestDurationMs` عبر `NfrTimingValues` عند التسجيل |
| غير متصل | 60 د | `HeartbeatTimeoutSeconds=3600` |
| ACK Timeout | 10 ث | `CommandTimeoutSeconds=10` (≠ TTL) |
| Command TTL | 120 ث | إلزامي عند التسجيل |
| سعة أحداث | 64 | إلزامي عند التسجيل |

مرجع المنتج: `D-03-NFR-008-OWNER-APPROVAL.md`.

## 2. التغييرات الفعلية

| ملف | التغيير |
|-----|---------|
| `Application/Common/Devices/NfrTimingValues.cs` | **جديد** — حل قيم NfrTiming → ثوابت معتمدة |
| `Application/Options/NfrTimingOptions.cs` | إضافة `CommandTtlSeconds`؛ توثيق v1 |
| `Application/Services/AdminServices/DeviceAdminService.cs` | حقن `IOptions<NfrTimingOptions>`؛ رفض سعة/TTL غير مطابقة (`UNAPPROVED_*`) |
| `Application/Dtos/AdminDtos/DeviceRegistrationDtos.cs` | تعليقات D-03 المعتمدة |
| `Domain/Constants/ApprovedDeviceSettings.cs` | (سابق) ثوابت v1 |
| اختبارات وحدة/تكامل | `NfrTimingValuesTests` · حدود heartbeat · تسجيل رافض · `MarkTimedOut` بحد 10ث |
| `docs/NFR-008-DEVELOPMENT-TIMING.md` | محدَّث للتنفيذ |
| `integration/integration-acceptance-matrix.md` | صف `NFR-008-VERIFY` → PARTIAL مع دليل Backend |

## 3. الأدلة التشغيلية

```text
dotnet build Backend.sln
# 0 Error / 0 Warning

dotnet test Application.Tests — Full
# Passed: 141 / Failed: 0 / Skipped: 0

dotnet test API.IntegrationTests — filter Registration|Ownership|Archive|MarkTimedOut_Uses_Approved|Offline_Device_Is_Rejected|Expired_Command|TimedOut_Blocks
# Passed: 24 / Failed: 0 / Skipped: 0  (Postgres ops 127.0.0.1:5433)
```

## 4. مصفوفة البطاقات

| بطاقة | التصنيف | دليل |
|-------|---------|------|
| ربط إعدادات الخادم بقيم D-03 | `VERIFIED` | `NfrTimingValues` + تسجيل يزرع المؤقتات ويرفض غير المعتمد |
| اختبار مهلة ACK 10ث + غير متصل 60د | `VERIFIED` | `MarkTimedOut_Uses_Approved_Ten_Second_Ack_Timeout_Boundary` · `DeviceConnectivityTests` · `Offline_Device_Is_Rejected` |
| توثيق NFR-008 في مصفوفة القبول | `VERIFIED` (مسودة محدَّثة) | صف `NFR-008-VERIFY` + هذا التقرير — تعليم `[x]` عند موافقة الإغلاق |
| رفض أمر منتهٍ | `VERIFIED` | `Expired_Command_Is_Not_Published_Or_Executed` (ضمن المرشّح) |

## 5. حدود

- لا إغلاق G1/G2 · لا قياس عتاد NVS · لا تفعيل MQTT إنتاجي.
- `NfrTiming: {}` يبقى فارغاً في appsettings الملتزم.
- أجهزة مسجّلة قديماً بقيم غير 64/120 لا تُهاجر تلقائياً في هذه المهمة.

## 6. الحكم

**CLOSED** بموافقة المالك: `APPROVE TASK CLOSURE: BE-T-13` (2026-12-02).

## 7. مقتطف هندسي

فصل **ACK Timeout** عن **Command TTL** يجب أن يظهر في التحقق عند التسجيل: رفض `commandTtlSeconds=10` (قيمة ACK) بـ `UNAPPROVED_COMMAND_TTL` يمنع خلط المهللتين في بيانات الجهاز. التحقق: اختبار التسجيل الرافض + `settings.CommandTtlSeconds > settings.CommandTimeoutSeconds` بعد تسجيل ناجح.
