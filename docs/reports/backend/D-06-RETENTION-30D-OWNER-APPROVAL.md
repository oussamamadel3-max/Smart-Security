# اعتماد مدة الاحتفاظ التشغيلي D-06 — 30 يوماً

| الحقل | القيمة |
|--------|--------|
| التاريخ | 2026-12-02 |
| المصدر | موافقة مالك صريحة على اعتماد مدة SRS (شهر ≈ 30 يوماً) وتوثيقها |
| النطاق | احتفاظ تشغيلي **على الخادم** (حوادث منتهية / أوامر طرفية / تدقيق مُعمَّر) |
| المدة المعتمدة | **30 يوماً** |
| الحكم | **`OWNER APPROVED — OPERATIONAL RETENTION DAYS = 30`** |

## ما يشمله الاعتماد

- تثبيت `OperationalRetentionDays = 30` كمبدأ تشغيلي معتمد للمنتج (مطابق لـ SRS).
- الإبقاء على `Enabled: false` حتى تفويض تفعيل صريح لكل بيئة.
- احترام BR-019: لا حذف أجهزة/ملكيات/حسابات ضمن مسار الاحتفاظ التشغيلي.

## ما لا يشمله

- إغلاق بوابة G0/G1/G2.
- تفعيل العامل على staging/production.
- `APPROVE TASK CLOSURE: BE-T-12` (ما لم يُصدر لاحقاً بشكل منفصل).
- سياسة طابور الأحداث على الجهاز (ESP) — تبقى تحت بند D-06 نطاق الجهاز في وثائق ESP.

## الملفات المحدَّثة

- `security_backEnd/docs/OPERATIONAL-RETENTION-D06.md`
- `security_backEnd/Application/Options/OperationalRetentionOptions.cs` (تعليق الحالة)
- `system-context.md` (صف D-06)
- `security_backEnd/backend-context.md`
- `docs/reports/backend/BE-T-12-report.md`
