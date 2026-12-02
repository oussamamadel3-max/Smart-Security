# BE-T-10 — مصفوفة تتبع سيناريوهات القبول الخلفية (SS-P9-030)

التاريخ: 2026-12-02 (إعادة تدقيق مقابل Postgres+Mosquitto المحلي)  
المهمة: `BE-T-10` / البطاقات `SS-P9-010` · `SS-P9-020` · `SS-P9-030`  
المرجع: خطة التطوير §12 · `integration/integration-acceptance-matrix.md` (`AC-T-01`…`AC-T-25`) · SRS القسم 12  
بوابة العقود: **G1 غير معتمدة** · MQTT إنتاجي في `appsettings`: **معطّل** (`Inbound.Enabled=false` · `LivePublishEnabled=false` · `Outbox.Enabled=false`) · FCM إنتاجي: **معطّل (Fake فقط)**

> هذه المصفوفة تتبع **دليل الخادم المحلي** فقط. نجاح اختبارات Backend لا يغلق `AC-T-*` على staging/ميداني ولا يغني عن اختبارات قبول المهام `BE-T-02`…`BE-T-09` المستقلة، ولا يعتمد `G1`/`G2`.  
> التصنيفات: `VERIFIED` · `PARTIAL` · `BLOCKED` · `NOT VERIFIED`.

## بيئة إعادة التحقق (2026-12-02)

| مورد | الحالة |
|------|--------|
| PostgreSQL | `smartsecurity-postgres` healthy · `127.0.0.1:5433` · عبر `ESP32_SECURITY_TEST_DB` |
| Mosquitto ops | `smartsecurity-mosquitto` healthy · `127.0.0.1:1883` · مستخدم اختبار `srv` (أسرار خارج التقرير) |
| بناء | `dotnet build Backend.sln` — 0 Errors / 0 Warnings |
| وحدات | `Application.Tests` — **136 Passed / 0 Failed / 0 Skipped** |
| تكامل كامل | `API.IntegrationTests` — **192 Passed / 0 Failed / 0 Skipped** (~19m 40s) |
| مرشّح Live MQTT | فلتر `FullyQualifiedName~LiveMqtt` — **17 Passed / 0 Failed / 0 Skipped** (~3m) |

## مفاتيح التصنيف

| التصنيف | المعنى |
|---------|--------|
| `VERIFIED` | نُفّذ اختبار خادمي يثبت الجزء الخلفي من السيناريو على PostgreSQL و/أو Mosquitto محلي مع دليل أمر/ملف |
| `PARTIAL` | جزء خادمي مثبت؛ ينقص عتاد/واجهة/G1 إنتاجي/Firebase حي/ميداني |
| `BLOCKED` | متعذر الآن بسبب اعتماد G1 أو غياب عتاد/قيم `D-03`/Ops ميداني |
| `NOT VERIFIED` | لا دليل خادمي كافٍ ضمن نطاق BE-T-10 |

## مسارات حرجة مطلوبة في التفويض

| المسار | دليل أساسي (2026-12-02) | النتيجة |
|--------|-------------------------|---------|
| `POST Command → Outbox → MQTT → COMMAND_ACK → حالة + سجل أمر` | `BackendAcceptancePathTests.Post_Command_Outbox_FakePublish_Ack_...` · `DeviceCommandLifecycleTests` · `LiveMqttBrokerIntegrationTests.Outbox_Dispatch_Delivers_ExecuteCommand_To_Real_Broker_Subscriber` · `LiveMqttInboundIntegrationTests.Http_Command_Reaches_Subscriber_...` · `Ack_Order_...` / `Late_Ack_After_Timeout_...` | **PARTIAL** — مسار Postgres + Mosquitto محلي `VERIFIED`؛ تفعيل إنتاجي وعقد G1 `BLOCKED` |
| `ALARM_EVENT → حفظ → طلب إشعار → EVENT_PERSISTED` | `AlarmEventIngestTests` · `BackendAcceptancePathTests.Alarm_Event_...` · `LiveMqttInboundIntegrationTests.Alarm_Loss_And_Fault_Are_Stored_And_EventPersisted_Is_Published` | **PARTIAL** — DB/Outbox + نشر عبر مستهلك/ناشر حي محلي `VERIFIED`؛ Firebase حي وG1 إنتاجي ناقصان |
| نقل / تعارض / مهلة / إعادة تسليم / حساب معطّل | `OwnershipTransferHttpTests` · `OwnerDeviceCommandHttpTests` · `DeviceCommandLifecycleTests` · `AuthHttpTests` · `BackendAcceptancePathTests.Disabled_Owner_...` · وحدات SS-P9-010 · TLS `Failed_Dispatch_Is_Retried_...` | **PARTIAL→VERIFIED** حسب الصف أدناه |

## مصفوفة AC-T مقابل اختبارات Backend

| AC-T | السيناريو | نطاق BE | اختبارات / رموز مرتبطة | التصنيف | ملاحظات (2026-12-02) |
|------|-----------|---------|------------------------|---------|----------------------|
| AC-T-01 | إنذار محلي بلا إنترنت | ESP | — | `NOT VERIFIED` | خارج الخادم |
| AC-T-02 | لا إنذار عند DISARM | ESP | — | `NOT VERIFIED` | خارج الخادم |
| AC-T-03 | ARM من الويب + تأخر ACK | BE+UI | `OwnerDeviceCommandHttpTests.Post_Arm_Returns_202_Pending_...` · `DeviceCommandLifecycleTests.CommandAck_...` · `TimedOut_Blocks_...` · `LiveMqtt*` مسار الأمر/ACK · وحدة `Http_Acceptance_Never_Changes_Confirmed_Arm_State` | `PARTIAL` | HTTP 202 لا يغيّر Arm؛ ACK يحدّث الحالة؛ MQTT المحلي مثبت. واجهة الويب وG1 إنتاجي ناقصان |
| AC-T-04 | إعادة أمر/حدث مرة واحدة | BE+ESP | `OwnerDeviceCommandHttpTests.Idempotent_Replay_...` · `AlarmEventIngestTests.Duplicate_And_Concurrent_...` · وحدات idempotency | `PARTIAL` | تكرار الخادم على PostgreSQL مثبت؛ تنفيذ العتاد مرة واحدة يحتاج ESP |
| AC-T-05 | أمران متعارضان | BE+Mobile | `OwnerDeviceCommandHttpTests.Concurrent_Conflicting_Commands_Only_One_Pending` · وحدة `Pending_Blocks_Conflicting_Commands` | `PARTIAL` | تعارض الخادم مثبت؛ هاتفان حقيقيان خارج النطاق |
| AC-T-06 | MUTE أثناء إنذار | BE+ESP+UI | `OwnerDeviceCommandHttpTests.Mute_Requires_Matching_Current_Alarm_Uid` · `DeviceCommandLifecycleTests.Mute_Command_Ack_Sets_MutedAt_...` | `PARTIAL` | بوابة الخادم + `MutedAt` مثبتان؛ صوت الجهاز/ESP ناقص |
| AC-T-07 | اختبار صفارة ثم إنذار | ESP | `OwnerDeviceCommandHttpTests.TestSiren_Rejected_During_Alarm_...` | `PARTIAL` | رفض الخادم أثناء إنذار؛ أولوية العتاد ESP |
| AC-T-08 | تعطل DB أثناء حدث | ESP+BE | `AlarmEventIngestTests.Rejected_Or_Failed_Ingest_...` · مسارات Outbox فشل/إعادة | `PARTIAL` | فشل الالتزام لا يُعد حفظاً؛ تعطل DB حقيقي على عتاد غير مختبر هنا |
| AC-T-09 | امتلاء سعة الأحداث | ESP | سعة v1=64 معتمدة (`D-03` 2026-12-02)؛ اختبار الامتلاء على عتاد | `NOT VERIFIED` | قيم المنتج معتمدة؛ إثبات الامتلاء يبقى ESP |
| AC-T-10 | نقل جهاز غير متصل | BE+ESP | `OwnershipTransferHttpTests.New_Owner_Offline_Is_Rejected_...` · `Prior_Owner_Loses_Access_...` · `New_Owner_Online_May_Accept_..._Holds_Until_Ownership_Ack` · وحدات publish-hold | `PARTIAL` | عزل API + حجز النشر حتى إقرار الملكية مثبتان على PostgreSQL؛ إقرار عتاد/OWNERSHIP_SYNC إنتاجي `BLOCKED` بـ G1 |
| AC-T-11 | جهاز/حساب أجنبي + قناة أجنبية | BE+ESP | `OwnerDeviceCommandHttpTests.Foreign_Owner_Cannot_Create_Command` · `LiveMqttTlsReliabilityTests.Acl_Still_Isolates_Devices_Over_Tls` | `PARTIAL` | رفض API + عزل ACL عبر TLS على Mosquitto اختباري مثبتان؛ عتاد ESP أجنبي ميداني ناقص |
| AC-T-12 | فشل FCM / إذن معطّل | BE+Mobile | `FcmNotificationDispatchTests.Temporary_Failure_...` · Fake FCM | `PARTIAL` | Fake فقط؛ Firebase الحي معطّل عمداً |
| AC-T-13 | انقطاع طاقة جهاز | ESP | — | `NOT VERIFIED` | خارج الخادم |
| AC-T-14 | بلا تشخيص → UNKNOWN | ESP+UI | عرض Owner/Admin لا يساوي «سليم» بلا دليل (T-04/T-08) | `PARTIAL` | منطق عرض خادمي؛ تحقق UI/عتاد جزئي |
| AC-T-15 | إعادة تشغيل VPS / نسخة | Ops | — | `NOT VERIFIED` | `ops` (BE-T-11 أثبت health على staging محلي سابقاً؛ ليس إثبات AC-T-15 الكامل) |
| AC-T-16 | PENDING ثم إقرار | BE+ESP+UI | `DeviceOwnershipHttpTests` (ربط/إقرار) · طابور OwnershipSync في النقل/الأرشفة | `PARTIAL` | PENDING/ACTIVE على الخادم مثبت؛ إقرار جهاز حي وإنتاج G1 ناقصان |
| AC-T-17 | TIMED_OUT ثم متعارض | BE | `DeviceCommandLifecycleTests.TimedOut_Blocks_Conflicting_Until_State_Reconciliation` · `LiveMqttInboundIntegrationTests.Late_Ack_After_Timeout_...` · وحدات timeout/block | `VERIFIED` (خادم/PostgreSQL + مسار حي محلي) | قيم المهلة v1 معتمدة (`D-03` 2026-12-02: ACK 10ث) |
| AC-T-18 | MUTE بمعرف حادثة تغيّر | ESP | بوابة `MuteTargetMismatch` على الخادم | `PARTIAL` | رفض الخادم عند عدم المطابقة؛ قرار الجهاز النهائي ESP |
| AC-T-19 | أرشفة + إبطال Broker | BE+Ops | `DeviceArchiveHttpTests` · `LiveMqttTlsReliabilityTests.Acl_Still_Isolates_Devices_Over_Tls` · واجهة Broker (No-Op تطويري في المسار الافتراضي) | `PARTIAL` | أرشفة+تاريخ على PostgreSQL مثبتان؛ إبطال ACL إنتاجي على بيئة تشغيل مشتركة ليس إثبات G2 |
| AC-T-20 | حساب معطّل برمز قديم | BE | `AuthHttpTests.Disabled_User_Access_Is_Rejected_Immediately` · `BackendAcceptancePathTests.Disabled_Owner_Cannot_Post_Command_...` · `AccountAccessRulesTests` | `VERIFIED` (خادم) | رفض `/me` و`POST` أمر |
| AC-T-21 | FK مركّب جهاز/حساس/حادثة | BE | `DatabaseConstraintTests` | `VERIFIED` | PostgreSQL |
| AC-T-22 | كتم مع بقاء الإشارة | ESP | — | `NOT VERIFIED` | سلوك صفارة عتاد |
| AC-T-23 | wasBuffered + ساعة غير موثوقة | BE+UI | `AlarmEventIngestTests.WasBuffered_And_Untrusted_Clock_...` · وحدات clock | `PARTIAL` | حفظ الخادم مثبت؛ عرض UI ناقص |
| AC-T-24 | نقل + إشعار معلّق + ADMIN_ALERT | BE | `OwnershipTransferHttpTests.Transfer_Cancels_Prior_Alarm_...` · `FcmNotificationDispatchTests.Ownership_Transfer_During_Queue_...` | `VERIFIED` (خادم/Fake FCM) | Firebase الحي خارج الإثبات |
| AC-T-25 | تسجيل بلا settings معتمدة | BE | `DeviceRegistrationHttpTests.Registration_Without_Approved_Settings_Is_Rejected_And_Atomic` | `VERIFIED` | لا جهاز جاهز بلا إعدادات معتمدة |

## بطاقات BE-T-10

| بطاقة | الحالة التنفيذية | دليل 2026-12-02 |
|-------|------------------|-----------------|
| SS-P9-010 | **منفَّذة** (وحدات قواعد) | `Application.Tests` **136/136 Passed** — قواعد أوامر/ملكية/حوادث/حساب |
| SS-P9-020 | **منفَّذة محلياً** (PostgreSQL + Mosquitto) | `API.IntegrationTests` **192/192 Passed**؛ منها `LiveMqtt*` **17/17** ضد ops Mosquitto + حاويات disposable (TCP/TLS). **لا يعني تفعيل MQTT إنتاجي ولا اعتماد G1** |
| SS-P9-030 | **محدَّثة** | هذا الملف |

## حدود صريحة — ما لا تثبته هذه الجولة

1. **G1 غير معتمدة** — لا محضر اعتماد عقود، ولا تغيير حكم البوابة.
2. إعدادات التطبيق الملتزمة تُبقي MQTT الحي/Outbox/TLS الإنتاجي **معطّلاً** (`Committed_AppSettings_Keep_*` ناجحة).
3. Firebase/`Fcm:Enabled` يبقيان معطّلين؛ Fake لا يغني عن قبول FCM الحي لـ AC-T-12.
4. سيناريوهات ESP/ميداني/واجهة (`AC-T-01/02/13/15/22` وغيرها جزئياً) تبقى خارج إثبات الخادم.
5. نجاح BE-T-10 المحلي **لا** يغلق رسمياً `BE-T-05`…`BE-T-07` ولا يستبدل مصفوفة G2 staging/ميداني.
6. الإغلاق الرسمي لـ BE-T-10 يتطلب موافقة صريحة: `APPROVE TASK CLOSURE: BE-T-10` — دون تعليم `[x]` أو تحديث نسب نهائية قبلها.
