# المهمة الحالية — التشغيل والبيئات

status: closed — APPROVE TASK CLOSURE: OPS-T-03 (2026-11-30) — DEP-OPS-03 (HTTPS حي عام) خارجي معلّق
task: نشر الخدمات والصحة (OPS-02 / OPS-04 / OPS-05)
srs: خطة OPS-02…05
parent: T-03 / deploy & health
branch: (محلي)
worktree: C:/Users/Osama/Desktop/SmartSecurity/ops

## المطلوب (من البطاقة)

1. OPS-02 نشر معزول + MQTT/TLS (قالب؛ MQTT API معطّل)
2. OPS-04 بدء/إيقاف وصحة ومساحات دائمة
3. OPS-05 إصدار محدد + خطة رجوع
4. اختبار HTTPS حقيقي Cookie/CSRF/CORS
5. probes منفصلة live/ready + فشل DB
6. قائمة خدمات مقيّدة بما نُفّذ

## تم (برمجي/محلي — بلا إغلاق)

- [x] `/health/live` و`/health/ready` + Forwarded Headers
- [x] `ops/staging/*` Compose/Dockerfile/Caddy/ROLLBACK/HTTPS-ACCEPTANCE
- [x] سكربتات `Test-OpsT03*.ps1`
- [x] HealthProbeTests 3/3 + ForwardedHeadersSetupTests 3/3
- [x] بناء صورة `smartsecurity-api:local-stg` وإقلاع المكدس محلياً (`Test-StagingLocalRuntime.ps1` PASS)
- [ ] HTTPS حي H1–H7 على مضيف staging عام — **NOT VERIFIED** (DEP-OPS-03 / DEP-WEB-01)

## تحقق

- [x] `Test-OpsT03.ps1` PASS (config/network/https-checklist/secrets)
- [x] Local Runtime: live/ready عبر HTTPS مختبر، restart، volume بعد `down` بلا `-v`
- [x] `APPROVE TASK CLOSURE: OPS-T-03` — وافق المالك صراحة 2026-11-30
- الحكم: **OPS-T-03 CLOSED — DEP-OPS-03 (HTTPS حي عام) يبقى خارجياً معلّقاً بقرار مالك**
- **SOFTWARE COMPLETE ≠ STAGING VALIDATED** — لا ادّعاء بنشر VPS فعلي أو HTTPS حي حقيقي

## ثوابت

G0=`NOT CLOSED` · G1=`BLOCKED` · G2=`NOT CLOSED` · MQTT Production=`DISABLED`  
Official **30/50 (60%)** · Ops **3/6** بعد إغلاق OPS-T-03 (2026-11-30).

## التالي

- OPS-T-04 و/أو OPS-T-05 (كلاهما تنفيذ برمجي كامل بانتظار `APPROVE TASK CLOSURE` مستقلة) و/أو INT-T-04 — بتفويض START صريح لكل بطاقة. **لا بدء تلقائي**.

## استكمال برمجي 2026-11-22 (تفويض Autonomous Sequential Ops/Integration)

- **OPS-T-04** (نسخ/استعادة): **SOFTWARE COMPLETE (LOCAL RUNTIME VALIDATED) — EXTERNAL HOST SCHEDULING PENDING**. تمرين كامل 7/7 PASS مرتين. التقرير: `docs/reports/ops/OPS-T-04-report.md`.
- **OPS-T-05** (مراقبة/correlation): **SOFTWARE PARTIAL** — فحص صحة/قرص/أسرار 6/6 PASS؛ لوحة/تنبيه دائم لم يُبنَ (فجوة برمجية مسجَّلة). التقرير: `docs/reports/ops/OPS-T-05-report.md`.
- **OPS-T-06** (ميداني): **BLOCKED BY HARDWARE/FIELD** — لا عمل برمجي ممكن. التقرير: `docs/reports/ops/OPS-T-06-report.md`.
- **لا إغلاق رسمي لأي بطاقة. لا تغيير على 26/50 أو Ops 2/6.** التقرير الموحد: `docs/reports/software-completion/OPS-INT-FINAL-SOFTWARE-COMPLETION-REPORT.md`.

## جولة إغلاق الفجوات 2026-11-22 (تفويض OPS + INTEGRATION — FINAL SOFTWARE GAP CLOSURE)

- **OPS-T-04**: تدقيق أمني كشف أن AES-256-CBC بلا HMAC لا يكشف تلاعباً (مُثبَت عملياً)؛ أُضيف HMAC-SHA256 مرتبط بكلمة السر + حماية ACL للملفات المفكوكة + تسليم تنبيه حقيقي + جدولة قابلة للنشر. **10/10 PASS** مرتين. التقرير مُحدَّث.
- **OPS-T-05**: الفجوة السابقة (لا لوحة/تنبيه) **عولجت** — مراقبة دورية + لوحة HTML متولّدة + تنبيه حقيقي عند الحافة + اختبار فشل/تعافي فعلي. **13/13 PASS** مرتين. الحكم الجديد: **SOFTWARE COMPLETE**.
- **OPS-T-06**: بلا تغيير — يبقى BLOCKED BY HARDWARE/FIELD.
- **لا إغلاق رسمي. لا تغيير على 26/50 أو Ops 2/6 أو أي بوابة.** التقرير التكميلي: `docs/reports/software-completion/OPS-INT-FINAL-GAP-CLOSURE-REPORT.md`.
