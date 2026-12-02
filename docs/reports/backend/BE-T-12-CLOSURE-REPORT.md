# BE-T-12 — تقرير الإغلاق الرسمي

| الحقل | القيمة |
|--------|--------|
| المهمة | `BE-T-12` / `T-12` — الاحتفاظ التشغيلي وأرشفة السجلات |
| تاريخ الإغلاق | 2026-12-02 |
| موافقة المالك | `APPROVE TASK CLOSURE: BE-T-12` |
| مدة D-06 | **30 يوماً** — `OWNER APPROVED` (`D-06-RETENTION-30D-OWNER-APPROVAL.md`) |
| الحكم | **BE-T-12 CLOSED — OPERATIONAL RETENTION POLICY + SAFE PURGE ACCEPTED** |
| نطاق القبول | سياسة مدة + عامل تنظيف آمن (FK) + عدم محو أثر الملكية/الجهاز — **العامل يبقى `Enabled=false` حتى تفويض بيئة** |

---

## 1. شروط القبول والأدلة

| شرط القبول / البطاقة | الدليل | النتيجة |
|----------------------|--------|---------|
| سياسة مدة مرتبطة بـ D-06 | `OPERATIONAL-RETENTION-D06.md` + اعتماد المالك 30 يوماً | **VERIFIED** |
| عامل أرشفة/تنظيف آمن مع قيود FK | `OperationalRetentionService` يحذف notifications/deliveries قبل alarms؛ لا يحذف devices/ownerships/accounts | **VERIFIED** (كود + اختبار) |
| بعد المدة لا تبقى صفوف تشغيلية بلا سياسة | `Purge_Removes_Stale_Operational_Rows_But_Keeps_Device_Ownership` على Postgres ops المحلي (`127.0.0.1:5433` / `ss_dev`) | **Passed 1/1** (إعادة تشغيل 2026-12-02) |
| الحذف الإداري لا يمحو التاريخ المطلوب | `Admin_Archives_Unlinked_Device_Revokes_Credential_Broker_And_Keeps_History` | **Passed 1/1** (إعادة تشغيل 2026-12-02) |
| اختبار على staging | health `/health/workers/operational-retention` مُسجَّل؛ تشغيل API على `ops/staging` سبق إثباته في BE-T-11؛ **تفعيل العامل على بيئة staging لم يُنفَّذ** (`Enabled=false`) | **PARTIAL** — مقبول بإغلاق المالك مع بقاء التفعيل تفويضاً منفصلاً |

## 2. إعادة التشغيل المستقلة (جلسة الإغلاق)

```text
# ops Postgres healthy; ESP32_SECURITY_TEST_DB → 127.0.0.1:5433 / ss_dev
dotnet test API.IntegrationTests/API.IntegrationTests.csproj --no-build \
  --filter "FullyQualifiedName~OperationalRetentionTests.Purge_Removes_Stale_Operational_Rows_But_Keeps_Device_Ownership"
# Passed! - Failed: 0, Passed: 1, Skipped: 0, Total: 1, Duration: 1 m 44 s

dotnet test API.IntegrationTests/API.IntegrationTests.csproj --no-build \
  --filter "FullyQualifiedName~DeviceArchiveHttpTests.Admin_Archives_Unlinked_Device_Revokes_Credential_Broker_And_Keeps_History"
# Passed! - Failed: 0, Passed: 1, Skipped: 0, Total: 1, Duration: 1 m 8 s
```

محاولات سابقة في نفس الجلسة فشلت بسبب مصادقة خاطئة (مستخدم `postgres` على 5432) ثم مهلات `EnsureDeleted` بعد تعارض اتصالات؛ بعد `DROP DATABASE … WITH (FORCE)` وإعادة الاتصال بمكدس `ops` نجحت الاختبارات.

## 3. حدود الإغلاق — ما لا يعنيه

- **لا تفعيل عامل** على staging/production — يبقى `OperationalRetention:Enabled=false` حتى تفويض صريح لكل بيئة.
- **لا تخزين بارد إلزامي** ولا تغيير سياسة نسخ `ops`.
- **لا علاقة بـ G0/G1/G2** ولا MQTT/FCM إنتاجي.
- طابور أحداث ESP المحلي يبقى تحت نطاق عتاد D-06 في وثائق ESP.

## 4. الملفات المحدَّثة عند الإغلاق

- `security_backEnd/backend-development-tasks.md` (`[x]` لـ T-12 وبطاقاتها)
- `security_backEnd/backend-current.md` · `backend-progress.md` · `backend-context.md`
- `security_backEnd/docs/OPERATIONAL-RETENTION-D06.md`
- `system-context.md` · `system-progress.md`
- `docs/reports/backend/BE-T-12-report.md`
- **هذا الملف:** `BE-T-12-CLOSURE-REPORT.md`

## 5. العدادات

| العداد | قبل | بعد |
|--------|-----|-----|
| Backend | 7/13 | **8/13** |
| Official Progress | 32/50 (64%) | **33/50 (66%)** |

## 6. حالة البوابات

G0=`NOT CLOSED` · G1=`BLOCKED` · G2=`NOT CLOSED` · MQTT Production=`DISABLED` — **بلا تغيير**.

## 7. درس هندسي

مسار الاحتفاظ التشغيلي يجب أن يفصل «حذف صفوف تشغيلية منتهية بعد المدة» عن «كيانات الهوية والملكية». تنفيذ الحذف بترتيب يحترم FK (`notification_deliveries` → `notifications` → `alarm_events`) مع الإبقاء على `devices`/`device_ownerships` يمنع CASCADE غير الآمن ويحافظ على BR-019. التحقق العملي: بعد purge تبقى صفوف الملكية والجهاز بينما تختفي الأوامر/الحوادث المنتهية الأقدم من القطع.

**تحقق:** `OperationalRetentionService.PurgeEndedAlarmsAsync` و`Purge_Removes_Stale_Operational_Rows_But_Keeps_Device_Ownership`.

---

**توقف بعد هذا التقرير.** لا إغلاق تلقائي لأي بطاقة أخرى. لا بدء `BE-T-13` دون تفويض صريح.
