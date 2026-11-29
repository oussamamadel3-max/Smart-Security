# الأعمال المتبقية خارج الاستكمال البرمجي (Software-Only)

ملف مستقل — **لا** يُحسب ضمن إجمالي مهام النظام (50).  
يمثّل ما تعذّر إكماله إنتاجياً في مرحلة MOB-C-01…C-06 بسبب اعتماديات خارج `security_mobile`.

| # | العمل | السبب / الاعتماد | شرط القبول المستقبلي |
|---|--------|------------------|----------------------|
| R-01 | تهيئة Firebase Apps + APNs لكل flavor | **FCM-C-01 CLOSED** (Android projects/files) · iOS/APNs + اختبار استقبال حي ما زالا مؤجّلين — **لا إغلاق كامل لـ R-01** | iOS plists/APNs + رسالة اختبار على جهاز |
| R-02 | استبدال `NoOpFcmMessaging` بتنفيذ SDK حي | **FCM-C-03/C-04 SOFTWARE COMPLETE** (`FirebaseFcmMessaging` + `PushTokenLifecycle` منفَّذان ومُختبَران بالكامل على Android منطقياً) — توكن حقيقي/onTokenRefresh/إذن OS على جهاز فعلي ما زالت **غير مُثبَتة** (لا جهاز، ولا بناء APK ناجح بعد — انظر `docs/fcm/fcm-remaining-tasks.md` FCM-R-01/R-06) — **لا إغلاق كامل لـ R-02** | token حقيقي · onTokenRefresh · إذن OS على جهاز |
| R-03 | fg/bg/terminated + رسالة اختبار | **FCM-C-05 SOFTWARE COMPLETE** (عرض محلي + فتح إشعار مُنفَّذان ومُختبَران بـ test doubles؛ اكتُشف أن Backend يرسل Data Messages بحتة فعولِج ببنية `LocalNotificationsService`) — دليل ميداني حقيقي ما زال **غير مُثبَت** (لا جهاز — انظر FCM-R-07) — **لا إغلاق كامل لـ R-03** | دليل ميداني موثّق |
| R-04 | بناء/اختبار iOS | مؤجّل بموافقة المالك | بناء iOS + APNs |
| R-05 | soft-AP Wi-Fi فعلي بدل `UnavailableLocalProvisioningClient` | ESP-T-08 + إغلاق D-04 | عقد HTTP محلي + connected/failed/timeout من الجهاز |
| R-06 | استمرار الإنذار المحلي أثناء تغيير الشبكة | عتاد ESP | اختبار ميداني |
| R-07 | اختبار ACK/STATE وترتيب الرسائل | اعتماد **G1** | عقد معتمد + اختبارات ترتيب |
| R-08 | هاتفان / نقل ملكية متصل حيّ | Backend+جهاز+G1 | سيناريو قبول ميداني |
| R-09 | Server-side Pagination للسجلات | تعديل Backend/عقد — ممنوع في هذه المرحلة | query params معتمدة في integration |
| R-10 | تشغيل APK على جهاز/محاكٍ | ممنوع في قيود الاستكمال | إقلاع يدوي موثّق |
| R-11 | مطابقة بصرية pixel-perfect لـ `design/index.html` | لا لقطات مقارنة في البيئة | screenshots جنب-إلى-جنب عند توفر بيئة عرض |
| R-12 | عرض `healthCode` / تأهيل pill الحماية عند `FAULT`/`UNKNOWN` (S1 UX) | أُنجزت برمجياً 2026-11-29 (`DeviceSafetyPresentation` + `DeviceCard`/`DeviceDetailPage`/`DeviceStatusLabels` + `device_safety_ux_test.dart`؛ تحقق ميداني عبر `DEP-SAFE-01`) | قاعدة عرض مركّبة + اختبار؛ تحقق عتادي لاحق |
| R-13 | اختبارات حراس الأوامر (parity مع Web `device_detail_command_guards_test`) | **مكتملة برمجياً 2026-11-29** (`security_mobile/test/features/devices/device_detail_command_guards_test.dart` — 84/84 `flutter test` PASS) | — (تم التحقق آلياً) |

## تمييز صريح

| المفهوم | الحالة بعد MOB-C-* |
|---------|---------------------|
| اكتمال تنفيذ العميل البرمجي الممكن بدون Firebase/ESP/G1/جهاز | **مكتمل** (C-01…C-06) |
| القبول الإنتاجي الكامل لـ MOB-T-01…T-08 + ميداني | **غير مكتمل** — انظر الجدول أعلاه |
