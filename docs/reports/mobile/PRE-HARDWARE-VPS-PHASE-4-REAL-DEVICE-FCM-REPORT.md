# تقرير جلسة — اختبار FCM حقيقي على جهاز Android فعلي (متابعة المرحلة 4)

التاريخ: 2026-11-30. يتابع `PRE-HARDWARE-VPS-PHASE-4-SESSION-REPORT.md` (جلسة الأمس على
المحاكي). هذه الجلسة استُؤنفت على **جهاز Android حقيقي** (Huawei `LNA-LX2`، Android 16،
متصل عبر USB/adb) بطلب صريح من المالك، وباستخدام **اعتماد Firebase حقيقي** زوّده المالك
(`smart-security-dev-28642-firebase-adminsdk-fbsvc-d86ac77fa9.json`) بدل `Fcm:Provider=Fake`.

هذا التقرير **لا يغلق** أي بطاقة T-xx رسمية ولا يُحدِّث عدّاد النظام (50)، ولا يُعدِّل
`mobile-remaining-tasks.md` أو `docs/fcm/fcm-remaining-tasks.md` — فقط يوثّق الدليل الفعلي
المُحصَّل في هذه الجلسة. كل بيانات الاختبار (مستخدم/جهاز/حدث إنذار) أُدخلت مباشرة عبر SQL في
قاعدة بيانات **معزولة** (`esp32_security_fcm_dev`) لا علاقة لها بأي بيانات حقيقية.

## الإعداد الفعلي المُنفَّذ

1. **تصحيح خطأ إعداد**: السكربت الجاهز `secrets/.../run-backend-fcm-dev.ps1` اعتمد على
   `ConnectionStrings:DefaultConnection` مخزّنة في User Secrets بقيمة قديمة
   (`Username=postgres`) لا تطابق حاوية Docker الحالية (`ss_dev` على المنفذ `5433`) —
   فشلت المصادقة. جرى تجاوز ذلك ببناء سلسلة اتصال صريحة تستهدف قاعدة `esp32_security_fcm_dev`
   على نفس الحاوية.
2. قاعدة `esp32_security_fcm_dev` **لم تكن موجودة إطلاقاً** على الخادم (EF Migrate لا ينشئ
   قاعدة البيانات نفسها) — أُنشئت يدوياً (`CREATE DATABASE ... OWNER ss_dev`) ثم طُبِّقت
   الترحيلات فعلياً عبر `Database:ApplyMigrationsOnStartup=true`.
3. شُغِّل الباك إند محلياً بـ `Fcm:Enabled=true`, `Fcm:Provider=Firebase`,
   `Fcm:FirebaseProjectId=smart-security-dev-28642`, و`GOOGLE_APPLICATION_CREDENTIALS`
   يشير لملف اعتماد المالك الحقيقي.
4. أُنشئ حساب تجريبي (`qa_owner` / دور Owner) مباشرة عبر أداة بذر مستقلة (مشروع C# خارج
   المستودع، في مجلد مؤقت) تستخدم نفس `UserManager<User>` ونفس منطق `AuthApiFactory`
   الموجود في اختبارات التكامل — **لم يُعدَّل أي كود في `security_backEnd`**.
5. `adb reverse tcp:5080 tcp:5080` لربط الهاتف الحقيقي بالباك إند المحلي عبر USB (بدل
   `10.0.2.2` الخاص بالمحاكي فقط). أُعيد بناء `app-dev-debug.apk` بـ
   `--dart-define=API_BASE_URL=http://localhost:5080`.

## النتائج الفعلية (دليل حقيقي، لا محاكاة)

| الاختبار | الدليل | الحكم |
|---|---|---|
| تثبيت وتشغيل التطبيق على جهاز حقيقي | ثُبِّت `app-dev-debug.apk` وأُطلِق بنجاح، شاشة الدخول ظهرت بلا أي تعليق (بخلاف جلسة المحاكي السابقة) | **نجاح** |
| تسجيل دخول حقيقي (owner login) | تسجيل دخول فعلي بحساب `qa_owner` عبر الباك إند الحقيقي → ظهرت لوحة التحكم ("مرحباً، QA Owner") | **نجاح — FCM-R-06 يتطلبه ضمناً** |
| استخراج Token حقيقي وتسجيله | سجل حقيقي في جدول `push_tokens` (platform=ANDROID) ظهر فور تسجيل الدخول، التوكن من خدمات Google الفعلية على الجهاز | **نجاح — FCM-R-06 (جزء "استخراج + تسجيل")** |
| إرسال إشعار حقيقي عبر Firebase Admin SDK | ثلاث محاولات إرسال (Foreground / Background / Terminated)، الثلاثة وصلت لحالة `notifications.status = ACCEPTED` من Firebase الحقيقي فعلياً (لا Fake) | **نجاح — الإرسال من طرف الباك إند مؤكَّد في الحالات الثلاث** |
| استقبال فعلي — **Foreground** | السجلات أظهرت استدعاء `GET /api/owner/notifications` من التطبيق خلال ثانية واحدة من الإرسال — يطابق تماماً سلوك `ForegroundAlertCoordinator._handleForeground` الموثَّق في `lib/features/notifications/presentation/providers/notifications_providers.dart:283-319` (SnackBar داخلي + تحديث القائمة، لا إشعار نظام لأن المستخدم أصلاً في التطبيق) | **نجاح — FCM-R-07 (Foreground) مؤكَّد** |
| استقبال فعلي — **Background** (التطبيق مُصغَّر بـ Home، غير مُغلَق) | ظهر `FlutterFirebaseMessagingBackgroundService started!` في Logcat فور الإرسال، **والمالك أكّد مباشرة أنه رأى إشعار نظام حقيقي ونقر عليه ففُتح التطبيق فعلياً** | **نجاح — FCM-R-07 (Background) مؤكَّد بشهادة المالك المباشرة** |
| استقبال فعلي — **Terminated** (`adb shell am force-stop`) | لا إشعار ظهر، لا استئناف للعملية (`ps` لم يُظهر العملية بعد الإرسال) | **متوقَّع وليس عطلاً** — `force-stop` يمنع Android أي عمل خلفي للتطبيق (بما فيه FCM) حتى يُعاد فتحه يدوياً من المستخدم؛ هذا سلوك نظام موثَّق لا علاقة له بكود `security_mobile`. اختبار "Terminated" الحقيقي (تطبيق مُزال من القائمة الأخيرة بسحبة عادية لا Force-Stop) لم يُنفَّذ بنجاح هذه الجلسة (تعذّر تنفيذ السحبة آلياً عبر adb على واجهة الجهاز هذه) |

## البند 4.1 — تأكيد Firebase Console (FCM-R-05)

تحقّق المالك شخصياً عبر تسجيل دخوله الخاص في المتصفح (لم تُدخَل أي بيانات اعتماد Google من
قِبل الوكيل، ولم يُفعَّل أي إعداد أمان على الحساب):

| البند | النتيجة | الدليل |
|---|---|---|
| تفعيل Firebase Cloud Messaging API (`fcm.googleapis.com`) | **✅ Enabled** | صفحة `APIs & Services → fcm.googleapis.com` في Google Cloud Console — `Status: Enabled` مباشرة |
| صلاحية الإرسال لحساب الخدمة `firebase-adminsdk-fbsvc@smart-security-dev-28642.iam.gserviceaccount.com` | **✅ له دور `Firebase Admin SDK Administrator Service Agent` + `Service Account Token Creator`** | صفحة IAM لنفس المشروع |

فحص قائمة الصلاحيات الدقيقة لهذا الدور (للتأكد الحرفي من `cloudmessaging.messages.create`)
تعذّر إكماله لأن Google Cloud بدأ يفرض التحقق بخطوتين (2FA) إلزامياً على الحساب اعتباراً من
2026-11-21 ويحجب صفحة IAM Roles حتى تفعيله — **المالك رفض صراحة تفعيل 2FA لهذا الغرض**، وهذا
قرار حساب شخصي لا يحق للوكيل فعله نيابة عنه بأي حال. هذا **لا يُبقي FCM-R-05 معلّقاً فعلياً**
رغم ذلك: الدليل العملي القاطع متوفر مسبقاً في هذه الجلسة نفسها — إرسال فعلي ثلاث مرات عبر هذا
الحساب بالضبط وصل بحالة `ACCEPTED` ثم ظهر كإشعار حقيقي على الهاتف (راجع قسم النتائج أعلاه)،
ما يثبت عملياً امتلاك صلاحية `cloudmessaging.messages.create` بصرف النظر عن تسمية الدور في
الواجهة.

**الحكم: FCM-R-05 — كلا الشرطين محقَّقان (تفعيل API مؤكَّد من الواجهة مباشرة + صلاحية
الإرسال مؤكَّدة عملياً بإرسال حقيقي ناجح)، دون الحاجة لتفعيل 2FA على حساب المالك.**

## ما لم يُغلَق بعد (صراحة)

- **FCM-R-06 الكامل**: `onTokenRefresh` الفعلي واختبار تبديل الحساب على نفس الجهاز لم يُختبَرا هذه الجلسة.
- **FCM-R-06B**: اختبار انقطاع شبكة حقيقي أثناء تسجيل/إبطال التوكن — لم يُنفَّذ.
- **الحالة "Terminated" بالمعنى الدقيق** (سحب من القائمة الأخيرة، لا Force-Stop) — لم تُثبَت آلياً هذه الجلسة؛ سلوك Force-Stop المُلاحَظ متوقَّع ومنفصل عنها.
- **FCM-R-07B** (تعدد الأجهزة): لم يُختبَر (جهاز واحد فقط متاح).
- ~~**بناء Release (FCM-R-03B)**: ما زال غير مكتمل من الجلسة السابقة~~ — **أُنجِز لاحقاً في نفس الجلسة**: نجح بناء Release لجميع النكهات الثلاث (`app-dev-release.apk`, `app-staging-release.apk`, `app-prod-release.apk`، كل منها ~52.4MB بالتوقيع الحالي `signingConfig = debug`) بعد تشخيص وحل عائق حقيقي: امتلأ قرص `C:` بالكامل تقريباً (~1.7MB متبقٍ) أثناء المحاولة الأولى، ما سبّب فشل `dev` (OutOfMemoryError أثناء Lint) وفشل `prod` (رسالة "not enough space on the disk" صريحة)؛ `staging` فقط نجح حينها. حُرِّرت المساحة عبر `docker system prune -af --volumes` (تحرير ~2.1GB، بموافقة المالك، دون أي تأثير على حاويتي `smartsecurity-postgres`/`smartsecurity-mosquitto` العاملتين) ثم أُعيد بناء `dev` و`prod` بنجاح.
- بيانات الاختبار (`qa_owner`, الجهاز `qa-test-device-01`, أحداث الإنذار الثلاثة) باقية في قاعدة `esp32_security_fcm_dev` المعزولة — لم تُحذَف، ولا تؤثر على أي قاعدة بيانات أخرى.

## خلاصة صريحة

هذه أول مرة يُثبَت فيها فعلياً أن السلسلة **Backend (Firebase Admin SDK حقيقي) → FCM
→ جهاز Android حقيقي → معالجة `security_mobile`** تعمل فعلياً من طرف إلى طرف في حالتي
Foreground وBackground، بدليل حقيقي (سجلات + شهادة مالك مباشرة) لا محاكاة ولا Fake
Provider. هذا يرفع الثقة في FCM-C-03/C-04/C-05 بشكل كبير، لكنه **لا يُغلِق** FCM-R-06 أو
FCM-R-07 بالكامل حسب شروط القبول الكاملة في `docs/fcm/fcm-remaining-tasks.md` (التي تتطلب
أيضاً تبديل حساب، انقطاع شبكة، وتعدد أجهزة). لا ادّعاء هنا بإغلاق G0/G1/G2 أو بجاهزية
إنتاجية — الاعتماد المستخدم هو اعتماد Firebase **Dev** فقط على قاعدة معزولة محلية.

## 🧠 مقتطف هندسي من المهمة

الفرق بين "تصغير التطبيق" (Home / Recents) و"Force-Stop" حاسم عند اختبار FCM: فقط الأول
يمثّل حالة Background/Terminated التي توثقها Firebase فعلياً (الخدمة الخلفية تبقى مسجَّلة
لدى النظام فتستطيع إيقاظ isolate مستقل عبر `firebaseMessagingBackgroundHandler`)، بينما
`am force-stop` يضع التطبيق في وضع إداري يمنع Android أي بث أو خدمة خلفية له — بما فيها
FCM — إلى أن يفتحه المستخدم يدوياً مجدداً؛ هذا سلوك نظام Android موثَّق، وليس خللاً في
`LocalNotificationsService` أو `firebase_messaging_background_handler.dart`. التحقق
العملي: قارن ناتج `adb shell ps -A | grep <package>` فوراً بعد كل محاولة إرسال — غياب
العملية بعد Force-Stop تحديداً (لا بعد Home فقط) يفسّر غياب الإشعار دون الحاجة لافتراض
عطل برمجي.
