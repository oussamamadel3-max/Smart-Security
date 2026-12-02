# BE-T-12 — تقرير جولة الاستكمال البرمجي + الإغلاق

**ما نُفِّذ (2026-11-22):** `IOperationalRetentionService` + hosted service (افتراضي `Enabled=false`)؛ وثيقة `OPERATIONAL-RETENTION-D06.md`.  
**2026-12-02:** المالك اعتمد مدة الاحتفاظ التشغيلي **30 يوماً** — انظر `D-06-RETENTION-30D-OWNER-APPROVAL.md`.  
**إغلاق رسمي 2026-12-02:** `APPROVE TASK CLOSURE: BE-T-12` — انظر `BE-T-12-CLOSURE-REPORT.md`.

**اختبارات إعادة التحقق عند الإغلاق (ops Postgres `127.0.0.1:5433`):**
- `OperationalRetentionTests.Purge_Removes_Stale_Operational_Rows_But_Keeps_Device_Ownership` — **Passed 1/1**
- `DeviceArchiveHttpTests.Admin_Archives_Unlinked_Device_Revokes_Credential_Broker_And_Keeps_History` — **Passed 1/1**

**معلّق بعد الإغلاق (تشغيلي، ليس مانع بطاقة):** تفعيل العامل لكل بيئة بتفويض صريح؛ تنسيق تخزين بارد/نسخ ops إن لزم.  
**حكم:** **CLOSED** — RETENTION DAYS APPROVED · WORKER ENABLEMENT REMAINS PER-ENVIRONMENT  
**درس هندسي:** حذف notifications/deliveries قبل `alarm_events` يحترم FK RESTRICT دون المساس بصفوف الملكية.
