# ملاحظة — correlation scope في `AlarmEventIngestService` (اختياري)

التاريخ: 2026-12-01  
المصدر الأصلي للفجوة: `docs/reports/software-completion/BACKEND-FINAL-SOFTWARE-COMPLETION-REPORT.md` §6.A  
 («correlation في AlarmEventIngestService (اختياري؛ الأمر/command/outbox مغطّى)»)

## التحقق

عند قراءة الكود الحالي:

- `Application/Logging/ObservabilityLogScopes.cs` يعرّف `BeginDeviceMessage(deviceId, messageId)`.
- `AlarmEventIngestService.IngestAsync` يفتح النطاق بعد تحليل الحمولة وقبل منطق القبول/الرفض:

```csharp
using var _logScope = ObservabilityLogScopes.BeginDeviceMessage(_logger, parsed.DeviceId, parsed.MessageId);
```

- نفس النمط يتكرر في مسارات داخلية أخرى في الملف (أسطر ~621 / ~657 / ~688).
- اختبارات الوحدة تغطي خصائص النطاق في `Application.Tests/ObservabilityLogScopeTests.cs` (`Device_Message_Scope_Uses_DeviceId_And_MessageId_Without_Secrets`).

## الحكم

**لا تغيير كود مطلوب.** الفجوة الاختيارية المذكورة في تقرير الاستكمال **مُغلقة مسبقاً في المصدر**.  
هذه الملاحظة توثّق التحقق فقط؛ لا تغيّر عدّاد Backend الرسمي ولا تغلق BE-T-*.
