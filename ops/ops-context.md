# سياق المشروع — التشغيل والبيئات (`ops`)

آخر تحديث: 2026-12-01 (**إغلاق OPS-T-04 و OPS-T-05**؛ Ops **5/6**؛ النظام **32/50 (64%)**؛ G1 BLOCKED)  
السياق العام: [`../system-context.md`](../system-context.md) · التقدّم: [`ops-progress.md`](./ops-progress.md)

## الهوية

| الحقل | القيمة |
|--------|--------|
| المسؤولية | Compose محلي، عزل بيئات، نشر/صحة، نسخ، مراقبة، ميداني |
| التقنية | Docker Compose · PostgreSQL 16 · Mosquitto · Caddy قالب · probes live/ready |
| مسار العمل | `ops/` — T-01…T-05 مغلقة؛ T-06 BLOCKED BY HARDWARE/FIELD |
| لا يملك | منطق أعمال API · firmware · عقود G1 |

## مبادئ ملزمة

- لا أسرار في Git/صور.
- قوالب staging ≠ نشر VPS ≠ Staging Runtime Validated.
- MQTT/Outbox/FCM إنتاجي DISABLED.
- `/health/live` ≠ `/health/ready` ≠ اكتمال سلسلة الأمر.

## المهمة الجارية

- لا مهمة جارية قابلة للتنفيذ برمجياً — OPS-T-04 و OPS-T-05 مغلقتان 2026-12-01.
- التالية: **OPS-T-06** ميداني فقط عند توفر عتاد/موقع.
- التفاصيل: [`ops-current.md`](./ops-current.md)

## تتبّع المهام

| مهمة | الحالة |
|------|--------|
| T-01 | ✓ مغلقة |
| T-02 | ✓ مغلقة |
| T-03 | ✓ مغلقة 2026-11-30 (`DEP-OPS-03` خارجي معلّق) |
| T-04 | ✓ مغلقة 2026-12-01 (`DEP-OPS-04` خارجي معلّق) — `docs/reports/ops/OPS-T-04-CLOSURE-REPORT.md` |
| T-05 | ✓ مغلقة 2026-12-01 — `docs/reports/ops/OPS-T-05-CLOSURE-REPORT.md` |
| T-06 | معلّقة — BLOCKED BY HARDWARE/FIELD |

**ملخص:** 5/6 رسمي بعد إغلاق OPS-T-04 و OPS-T-05 (2026-12-01) · T-06 BLOCKED BY HARDWARE/FIELD · `DEP-OPS-03`/`DEP-OPS-04` خارجيان معلّقان
