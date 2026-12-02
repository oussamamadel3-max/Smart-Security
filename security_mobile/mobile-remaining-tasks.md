# الأعمال المتبقية خارج الاستكمال البرمجي (Software-Only)

ملف مستقل — **لا** يُحسب ضمن إجمالي مهام النظام (50).  
يمثّل ما تعذّر إكماله إنتاجياً في مرحلة MOB-C-01…C-06 بسبب اعتماديات خارج `security_mobile`.

| # | العمل | السبب / الاعتماد | شرط القبول المستقبلي |
|---|--------|------------------|----------------------|
| R-01 | تهيئة Firebase Apps + APNs لكل flavor | **FCM-C-01 CLOSED** (Android projects/files) · iOS/APNs + اختبار استقبال حي ما زالا مؤجّلين — **لا إغلاق كامل لـ R-01** | iOS plists/APNs + رسالة اختبار على جهاز |
| R-02 | استبدال `NoOpFcmMessaging` بتنفيذ SDK حي | **FCM-C-03/C-04 SOFTWARE COMPLETE** + **أُثبت على جهاز حقيقي 2026-11-30** (Huawei LNA-LX2): Token حقيقي من Google استُخرج وسُجِّل، إذن OS ممنوح، إبطال عند الخروج وتبديل حساب بلا تسريب مؤكَّدان بدليل DB حقيقي (راجع `docs/fcm/fcm-remaining-tasks.md` FCM-R-06). **`onTokenRefresh` نفسه وحده يبقى غير مُثبَت** (حدث نادر، لا يمكن فرضه حتمياً بدون مسح بيانات التطبيق) — **لا إغلاق كامل لـ R-02 لهذا السبب فقط** | token حقيقي ✓ · إذن OS ✓ · onTokenRefresh ✗ (متبقٍّ) |
| R-03 | fg/bg/terminated + رسالة اختبار | **FCM-C-05 SOFTWARE COMPLETE** + **أُثبت كاملاً على جهاز حقيقي**: Foreground ✅ وBackground ✅ (2026-11-30) و**Terminated الحقيقي ✅ 2026-12-01** عبر إغلاق Recents ثم إشعار نظام + نقر `SELECT_NOTIFICATION` — راجع `docs/reports/mobile/FCM-R-07-TERMINATED-REPORT.md` و`docs/fcm/fcm-remaining-tasks.md` FCM-R-07 | Foreground ✓ · Background ✓ · Terminated الحقيقي ✓ |
| R-04 | بناء/اختبار iOS | مؤجّل بموافقة المالك | بناء iOS + APNs |
| R-05 | soft-AP Wi-Fi فعلي بدل `UnavailableLocalProvisioningClient` | ESP-T-08 + إغلاق D-04 | عقد HTTP محلي + connected/failed/timeout من الجهاز |
| R-06 | استمرار الإنذار المحلي أثناء تغيير الشبكة | عتاد ESP | اختبار ميداني |
| R-07 | اختبار ACK/STATE وترتيب الرسائل | اعتماد **G1** | عقد معتمد + اختبارات ترتيب |
| R-08 | هاتفان / نقل ملكية متصل حيّ | **✅ مكتمل 2026-12-01 — OWNER VERIFIED** عبر بُعد FCM في `FCM-R-07B` (إقرار مالك؛ انظر `docs/reports/fcm/FCM-R-07B-OWNER-VERIFIED-CLOSURE.md`). مسار G1/MQTT الرسمي للقبول الإنتاجي يبقى منفصلاً | — |
| R-09 | Server-side Pagination للسجلات | تعديل Backend/عقد — ممنوع في هذه المرحلة | query params معتمدة في integration |
| R-10 | تشغيل APK على جهاز/محاكٍ + جولة تفاعلية كاملة (عرض أجهزة، إرسال أوامر، `COMMAND_ACK`، سجلات/إشعارات، `healthCode`/S1) ضد Backend محلي + `esp32_sim.py` | ~~ممنوع في قيود الاستكمال~~ — **مكتمل فعلياً 2026-12-01** على جهاز Huawei LNA-LX2 حقيقي + Backend محلي (MQTT Inbound/Outbound/Outbox حي لأول مرة) + محاكي `esp32_sim.py` مكتوب هذه الجلسة مطابق لمخططات `docs/contracts/mqtt/v1` | **✅ مكتمل** — دليل حقيقي كامل: الجهاز ظهر "متصل" في لوحة التحكم فوراً بعد STATE أول؛ أمر **ARM** أُرسل من التطبيق → نُشر `EXECUTE_COMMAND` عبر Outbox → المحاكي استقبله ونفّذه ورد بـ`COMMAND_ACK` (status=EXECUTED) → التطبيق أظهر "تم تأكيد التنفيذ من الجهاز" فوراً وتحدَّثت شارة "الحماية مفعّلة"؛ `device_commands.status='EXECUTED'` و`acknowledged_at` مسجَّلان في DB؛ أمر ظاهر في تبويب "الأوامر" بسجل الجهاز. حدث إنذار حقيقي (`ALARM_EVENT`) نُشر من المحاكي فظهر فوراً في تبويب "الحوادث" (status=ACTIVE) **وأطلق إشعار FCM حقيقي تلقائياً** (status=ACCEPTED) — سلسلة ESP32(محاكى)→MQTT→Backend→Mobile+FCM كاملة بدون أي تدخل يدوي في قاعدة البيانات هذه المرة |
| R-11 | مطابقة بصرية pixel-perfect لـ `design/index.html` | **✅ مكتمل توثيقياً 2026-12-01** (بلا ادّعاء pixel-perfect): لقطات وضع الهاتف من `design/index.html` + screencap حي من Huawei LNA-LX2 (شاشة الإشعارات مع `ADMIN_ALERT`/`ALARM`). فرق تسمية التبويب الثالث (أحداث↔إشعارات) موثّق. التقرير: `docs/reports/mobile/MOBILE-R-11-VISUAL-COMPARISON-REPORT.md` · الأدلة: `docs/reports/mobile/evidence/visual-2026-12-01/` | screenshots جنب-إلى-جنب + فروقات موثّقة (لا pixel-perfect) |
| R-12 | عرض `healthCode` / تأهيل pill الحماية عند `FAULT`/`UNKNOWN` (S1 UX) | أُنجزت برمجياً 2026-11-29 (`DeviceSafetyPresentation` + `DeviceCard`/`DeviceDetailPage`/`DeviceStatusLabels` + `device_safety_ux_test.dart`؛ تحقق ميداني عبر `DEP-SAFE-01`) | قاعدة عرض مركّبة + اختبار؛ تحقق عتادي لاحق |
| R-13 | اختبارات حراس الأوامر (parity مع Web `device_detail_command_guards_test`) | **مكتملة برمجياً 2026-11-29** (`security_mobile/test/features/devices/device_detail_command_guards_test.dart` — 84/84 `flutter test` PASS) | — (تم التحقق آلياً) |

## تمييز صريح

| المفهوم | الحالة بعد MOB-C-* |
|---------|---------------------|
| اكتمال تنفيذ العميل البرمجي الممكن بدون Firebase/ESP/G1/جهاز | **مكتمل** (C-01…C-06) |
| القبول الإنتاجي الكامل لـ MOB-T-01…T-08 + ميداني | **غير مكتمل** — انظر الجدول أعلاه |
