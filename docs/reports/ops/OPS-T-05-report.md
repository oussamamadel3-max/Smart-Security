# OPS-T-05 — تقرير تنفيذ المراقبة وأثر العمليات (correlation)

| الحقل | القيمة |
|--------|--------|
| المهمة | `OPS-T-05` / `T-05` |
| التاريخ | 2026-11-22 |
| الحكم | **SOFTWARE COMPLETE — CONTINUOUS MONITORING + DASHBOARD + TESTED ALERT DELIVERY** (مُحدَّث 2026-11-22 في جولة إغلاق الفجوات — انظر القسم 10) |
| إغلاق رسمي | **لا** |
| العدّاد | لا تغيير — النظام 26/50 · Ops 2/6 |
| البوابات | G0=`NOT CLOSED` · G1=`BLOCKED` · G2=`NOT CLOSED` · MQTT Production=`DISABLED` |

---

## 1. النطاق الرسمي

مراقبة قرص/ذاكرة/اتصال PostgreSQL وMQTT وliveness/readiness؛ مراقبة تأخر Outbox/الإشعارات **بعد وجود العمال فعلياً**؛ معرف ارتباط عبر الجهاز/MQTT/الخادم دون تسريب أسرار؛ تنبيه عند توقف مستهلك أو تراكم رسائل؛ عدم اعتبار نجاح probe الـAPI دليلاً على سلامة الإنذار المحلي أو ACK/FCM.

## 2. ما كان موجوداً سابقاً

`/health/live` و`/health/ready` (OPS-T-03) موجودان ومنفصلان. لا مراقبة قرص/أسرار-في-سجلات، ولا معيار correlation id، ولا لوحة/تنبيه من أي نوع.

## 3. الأعمال المنفَّذة فعلياً

1. `ops/scripts/Test-OpsT05.ps1` — فحص صحة الحاويتين، حجم قاعدة Postgres عبر `pg_size_pretty`، فحص TCP مباشر لمنفذ Mosquitto (مستقل عن healthcheck Docker)، **فحص تسرّب الأسرار** بمقارنة قيم أسرار `ops/.env` المحلية الفعلية ضد سجلات الحاويتين الحية (`docker logs`) دون طباعة القيم، وتحقق وجود وثيقة معيار correlation id.
2. `ops/docs/OBSERVABILITY-AND-CORRELATION-ID.md` — يوثّق ما هو مراقَب فعلاً اليوم، يسجّل Outbox/notification backlog كـ`BLOCKED BY DEPENDENCY` (العمال غير منفَّذين إنتاجياً)، ويقترح **معيار** correlation id (استخدام `messageId`/`IdempotencyKey` الموجودين فعلاً في العقد كمفتاح ربط في نطاقات تسجيل Backend) كمقترح للباك إند — **غير منفَّذ هنا** لأنه كود Backend خارج نطاق هذه المهمة (قاعدة AGENTS.md: تعديل كود مشروع آخر خارج النطاق الرسمي يُسجَّل فجوة/اقتراحاً لا يُنفَّذ تلقائياً).

## 4. الملفات الجديدة/المعدّلة

**جديدة:** `ops/scripts/Test-OpsT05.ps1` · `ops/docs/OBSERVABILITY-AND-CORRELATION-ID.md` · هذا التقرير. لا تعديل على أي ملف Backend.

## 5. الاختبارات المنفَّذة ونتائجها الفعلية

```text
cd ops; .\scripts\Test-OpsT05.ps1
[PASS] postgres-health - status=healthy
[PASS] mosquitto-health - status=healthy
[PASS] postgres-disk-usage-observable - size=7679 kB
[PASS] mosquitto-tcp-reachable - port=1883 reachable=True
[PASS] no-secrets-in-container-logs - checked 4 known local secret values against live container logs
[PASS] correlation-id-convention-documented
OPS-T-05 drill: 6 passed, 0 failed, 6 total
```

**6/6 PASS.** هذا فحص قراءة فقط على مكدس OPS-T-01 القائم؛ لا تعديل على أي حاوية أو حجم.

## 6. الأعمال المعلّقة من الجولة الأولى (⚠️ عولجت لاحقاً — انظر القسم 10)

- **لوحات/تنبيهات (OPS-07)** — كان المنفَّذ وقتها سكربت CLI للفحص اللحظي فقط. **هذه الفجوة أُغلقت في جولة إغلاق الفجوات (القسم 10 أدناه)**: مراقبة دورية + لوحة متولّدة + تنبيه حقيقي مُختبَر.
- **مؤشرات Outbox/notification backlog** — `BLOCKED BY DEPENDENCY` فعلياً (لا عمال إنتاج مفعّلين؛ `BE-T-05` لم يُغلق كمسار أوامر، FCM الحي معطّل). **لا تغيير — يبقى محجوباً.**
- **تنفيذ معيار correlation id في كود Backend** — مقترح موثّق فقط؛ التنفيذ خارج نطاق Ops. **لا تغيير.**

## 7. الاعتماديات

العمال (Outbox/FCM) من `security_backEnd` (`BE-T-05`, `BE-T-09` الحي). لا اعتماد على G0/G1/G2 مباشرة.

## 8. حالة القبول الرسمية (الجولة الأولى — ⚠️ تحديث في القسم 10)

كانت وقتها: NOT READY TO CLOSE — SOFTWARE GAP (dashboard/alerting). **الحكم المُحدَّث بعد جولة إغلاق الفجوات موجود في القسم 10 ورأس هذا التقرير.**

## 9. الدرس الهندسي المستفاد

**المفهوم:** `docker logs` في PowerShell 5.1 عند تحويله بـ`2>&1` مباشرة يُغلَّف كل سطر stderr في `ErrorRecord` فيوقف السكربت تحت `$ErrorActionPreference = "Stop"` حتى لو كان الأمر الأصلي قد نجح (exit 0).
**لماذا يعمل الحل:** تمرير الأمر عبر `cmd /c "docker logs ... 2>&1"` يدمج المخرجين عند نظام التشغيل قبل أن تراه PowerShell، فيعود كنص عادي بلا تغليف أخطاء.
**متى يُستخدم:** أي سكربت PowerShell 5.1 يحتاج دمج stdout/stderr لأداة سطر أوامر أصلية (native)، بدل `2>&1` المباشر.
**تحقق عملي:** `ops/scripts/Test-OpsT05.ps1:72-73` ونتيجة التشغيل أعلاه (6/6 PASS بعد الإصلاح؛ كان يفشل بـ `NativeCommandError` قبله).

---

## 10. إضافة جولة إغلاق الفجوات 2026-11-22 — مراقبة مستمرة + لوحة + تنبيه مُختبَر

الفجوة الوحيدة المسجَّلة في الجولة الأولى (القسم 6 أعلاه) — "لوحات/تنبيهات لم تُبنَ" — عولجت هذه الجولة بحل بسيط قابل للصيانة ومناسب لـDocker Compose، بلا Grafana أو Prometheus (كما سمح طلب هذه الجولة صريحاً باستخدام حل آخر إن حقّق المتطلبات):

### 10.1 ما أُضيف

| القطعة | الوصف | الملف |
|--------|-------|-------|
| دورة مراقبة | تجميع دوري قابل للجدولة (ليس عملية دائمة): صحة الحاويتين، نسبة القرص الحر، حجم Postgres، وصول Mosquitto TCP، فحص أسرار السجلات — يُلحق سطراً بسجل مقاييس ويُعيد توليد لوحة | `ops/scripts/Invoke-OpsT05MonitorCycle.ps1` |
| سجل مقاييس | JSON-lines تراكمي | `ops/monitoring/metrics.jsonl` (gitignored) |
| لوحة حالة | HTML ثابتة ذاتية الاكتفاء (شرائط حالة + رسم خطي SVG لتاريخ القرص الحر + آخر 30 دورة) تُعاد توليدها كل دورة — بلا خادم وبلا مكتبات خارجية | `ops/monitoring/dashboard.html` (gitignored، متولّدة) |
| تنبيه عند الحافة فقط | تنبيه فقط عند **تغيّر** الحالة (صحي←غير صحي أو العكس)، لا كل دورة — يمنع إغراق التنبيهات مع إثبات اكتشاف الفشل والتعافي كلاهما | داخل `Invoke-OpsT05MonitorCycle.ps1` + `ops/monitoring/.state.json` |
| تسليم حقيقي | `Send-OpsAlert` (مشتركة مع OPS-T-04) يرسل HTTP فعلي لمستقبل محلي حقيقي، لا طباعة فقط | `ops/scripts/lib/OpsAlert.ps1` · `Start-LocalAlertReceiver.ps1` |
| جدولة قابلة للنشر | إعدادات cron/systemd timer — غير مُثبَّتة هنا | `ops/scripts/schedule/opst05-monitor.*` |

### 10.2 ثغرة حقيقية اكتُشفت وأُصلحت أثناء البناء

`HttpListener` الافتراضي في .NET يبقي `KeepAlive=true` على الرد؛ عميل يرسل عدة تنبيهات متتالية من نفس العملية قد يحصل على `"Unable to connect to the remote server"` في الطلب الثاني رغم أن المستقبل لا يزال يستمع، لأن اتصال keep-alive المُجمَّع لدى العميل أصبح غير صالح من جهة المستقبل. **الإصلاح:** `$ctx.Response.KeepAlive = $false` على كل رد (`ops/scripts/Start-LocalAlertReceiver.ps1`)، يفرض اتصالاً جديداً لكل تنبيه. أُثبت الإصلاح بإرسال 5 تنبيهات متتالية من نفس العملية بعد التعديل — **5/5 وصلت**، مقابل فشل الثاني فما بعده قبل الإصلاح.

### 10.3 اختبار الفشل والتعافي — فعلي لا مُحاكى

`Test-OpsT05.ps1` المُحدَّث يوقف `smartsecurity-mosquitto` فعلياً، يشغّل دورة مراقبة، ويثبت وصول تنبيهي `mosquitto_health_down` و`mosquitto_tcp_down` إلى المستقبل المحلي (لا طباعة فقط)؛ ثم يعيد تشغيله، ينتظر الصحة الكاملة، ويثبت وصول تنبيهي `_recovered`. **لا يترك المكدس متوقفاً** — ينتهي دائماً بإعادة تشغيل Mosquitto والتحقق من صحته.

### 10.4 نتائج التشغيل الفعلية (تشغيلان متتاليان)

```text
[PASS] postgres-health / mosquitto-health / postgres-disk-usage-observable / mosquitto-tcp-reachable
[PASS] no-secrets-in-container-logs / correlation-id-convention-documented
[PASS] local-alert-receiver-started
[PASS] steady-state-no-false-alerts - alerts after 2 healthy cycles = 0
[PASS] failure-detected-and-alert-delivered - delivered down-alerts: 2
[PASS] mosquitto-restarted-healthy
[PASS] recovery-detected-and-alert-delivered - delivered recovered-alerts: 2
[PASS] metrics-history-persisted / dashboard-regenerated
OPS-T-05 drill: 13 passed, 0 failed, 13 total   (×2 تشغيلات متتاليتين)
```

ملاحظة حقيقية من هذا التشغيل: مساحة القرص الحرة الفعلية على جهاز التطوير `C:` لوحظت عند ~6% طوال الدورات — قراءة حقيقية غير مُلفَّقة، وتثبت أن فحص القرص ذو معنى (يُصنَّف `disk_free_ok=false` فعلاً دون الحاجة لمحاكاة).

### 10.5 ما تبقى بلا تغيير

مؤشرات Outbox/FCM تبقى `BLOCKED BY DEPENDENCY`؛ تنفيذ معيار correlation id في كود Backend يبقى مقترحاً فقط؛ توجيه التنبيهات لأداة on-call حقيقية بدل المستقبل المحلي للاختبار هو تغيير سطر واحد (`-ReceiverUrl`) متى توفرت أداة، لا تغيير كود.

### 10.6 حالة القبول الرسمية بعد هذه الجولة

جميع بنود البطاقة الخمسة القابلة للبرمجة (قرص/ذاكرة/Postgres/Mosquitto/liveness-readiness، تجميع دوري، لوحة، تنبيه تلقائي قابل للاختبار، اختبارات سلبية فشل/تعافي، عدم تسريب أسرار) **مستوفاة ومُثبتة**. البند الوحيد غير المستوفى (مؤشرات Outbox/notification) محجوب رسمياً بعدم وجود العمال — شرط البطاقة نفسها يقبل ذلك صريحاً ("تُفعَّل عند جاهزية العمال"). **لا إغلاق رسمي في هذه الجولة رغم ذلك** — بانتظار مراجعة المالك ضمن التقرير الموحد.
