# سياق المشروع — التشغيل والبيئات (`ops`)

آخر تحديث: 2026-11-30 (**إغلاق OPS-T-03** بموافقة مالك؛ `DEP-OPS-03` خارجي معلّق؛ Ops **3/6**؛ النظام **30/50 (60%)**؛ G1 BLOCKED)  
السياق العام: [`../system-context.md`](../system-context.md) · التقدّم: [`ops-progress.md`](./ops-progress.md)

## الهوية

| الحقل | القيمة |
|--------|--------|
| المسؤولية | Compose محلي، عزل بيئات، نشر/صحة، نسخ، مراقبة، ميداني |
| التقنية | Docker Compose · PostgreSQL 16 · Mosquitto · Caddy قالب · probes live/ready |
| مسار العمل | `ops/` — T-01/T-02/T-03 مغلقة؛ T-04/T-05 برمجي مكتمل بانتظار موافقة إغلاق مستقلة |
| لا يملك | منطق أعمال API · firmware · عقود G1 |

## مبادئ ملزمة

- لا أسرار في Git/صور.
- قوالب staging ≠ نشر VPS ≠ Staging Runtime Validated.
- MQTT/Outbox/FCM إنتاجي DISABLED.
- `/health/live` ≠ `/health/ready` ≠ اكتمال سلسلة الأمر.

## المهمة الجارية

- لا مهمة جارية حالياً — OPS-T-03 مغلقة؛ OPS-T-04/T-05 تنفيذ برمجي كامل بانتظار تفويض `APPROVE TASK CLOSURE` منفصل لكل منهما.
- التفاصيل: [`ops-current.md`](./ops-current.md)

## تتبّع المهام

| مهمة | الحالة |
|------|--------|
| T-01 | ✓ مغلقة |
| T-02 | ✓ مغلقة |
| T-03 | ✓ مغلقة 2026-11-30 (`DEP-OPS-03` خارجي معلّق) |
| T-04 | تنفيذ برمجي كامل + تحقق محلي 7/7 — بانتظار موافقة الإغلاق (جدولة خارج مضيف تبقى مفتوحة) |
| T-05 | تنفيذ برمجي كامل 13/13 (بعد جولة إغلاق الفجوات 2026-11-22: مراقبة دورية + لوحة + تنبيه حقيقي) — بانتظار موافقة الإغلاق |
| T-06 | معلّقة — BLOCKED BY HARDWARE/FIELD |

**ملخص:** 3/6 رسمي بعد إغلاق OPS-T-03 (2026-11-30) · T-04/T-05 بانتظار موافقة إغلاق مستقلة · T-06 BLOCKED BY HARDWARE/FIELD — انظر `docs/reports/ops/OPS-T-03-CLOSURE-REPORT.md` و`docs/reports/software-completion/OPS-INT-FINAL-SOFTWARE-COMPLETION-REPORT.md`
