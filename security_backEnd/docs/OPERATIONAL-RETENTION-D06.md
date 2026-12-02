# Operational retention (BE-T-12) — D-06 alignment

**آخر تحديث:** 2026-12-02  
**مدة الاحتفاظ التشغيلي للخادم:** **`OWNER APPROVED — 30 DAYS`** (موافقة مالك صريحة: اعتماد مبدأ SRS «شهراً» كما هو مُرمَّز في الخيارات).

| الحقل | القيمة |
|--------|--------|
| الحكم على المدة | **معتمدة** — 30 يوماً تقويمياً للصفوف التشغيلية المستهدفة |
| تفعيل العامل | يبقى **`Enabled: false`** افتراضياً حتى تفويض تشغيل صريح لكل بيئة (staging/prod) |
| إغلاق بطاقة BE-T-12 | **مغلقة 2026-12-02** بموافقة `APPROVE TASK CLOSURE: BE-T-12` — انظر `docs/reports/backend/BE-T-12-CLOSURE-REPORT.md` |
| ليس | تخزين بارد إلزامي · حذف أجهزة/ملكيات/حسابات · مدة طابور ESP المحلي (نطاق جهاز في `HARDWARE-DECISIONS`) |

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

`OperationalRetentionDays=30` mirrors the approved owner duration. Enable the worker only on staging/ops hosts with **separate** owner authorization per environment — not an automatic production enablement.

## Owner decision log

| التاريخ | القرار |
|---------|--------|
| (SRS) | احتفاظ تشغيلي بالحوادث/الأوامر/التدقيق **شهراً**؛ BR-019 لا محو أثر الأرشفة الإدارية |
| 2026-11-21 | مبادئ D-06 مثبّتة؛ التحقق التشغيلي كان معلّقاً |
| **2026-12-02** | المالك: اعتماد المدة **30 يوماً** وتوثيقها («اذا كنت تراها مناسبة اعتمدها ووثقها») |

مرجع الإثبات البرمجي السابق: `docs/reports/backend/BE-T-12-report.md` · اعتماد المدة: `docs/reports/backend/D-06-RETENTION-30D-OWNER-APPROVAL.md`
