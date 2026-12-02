# تقرير FCM-R-09 — تفعيل Firebase حي لـ prod (Backend، محلياً فقط)

| الحقل | القيمة |
|--------|--------|
| المهمة | **FCM-R-09** (ملف مستقل `docs/fcm/fcm-remaining-tasks.md` — لا يُحسب ضمن عدّاد النظام 50 ولا عدّاد FCM 7) |
| التاريخ | 2026-12-02 |
| التفويض | المالك، داخل المحادثة: "فعّل prod أيضاً" — يتبع مباشرةً `APPROVE FCM-R-09: staging` المُنفَّذ في التقرير السابق |
| الحالة | **READY TO CLOSE (prod — محلياً)** — بانتظار `APPROVE TASK CLOSURE: FCM-R-09 (prod)` إن رغب المالك بإغلاق البند رسمياً |
| النطاق | Backend فقط · بيئة **prod** · مشروع `smart-security-pro-fbdeb` · **تفعيل محلي فقط — لا نشر VPS ولا إنتاج فعلي** |
| لم يُنفَّذ | نشر VPS/إنتاج فعلي · إرسال/استقبال إشعار حي بجهاز · Flutter/Web/ESP · Commit/Push |

مرجع نمط التنفيذ: نفس آلية `FCM-C-02-report.md` (dev) و[`FCM-R-09-STAGING-ACTIVATION-report.md`](./FCM-R-09-STAGING-ACTIVATION-report.md) (staging)، مُكرَّرة هنا لـ prod بتفويض مستقل كما يتطلب `FCM-R-09`.

---

## 1) قبل / بعد (prod)

| البند | قبل | بعد |
|-------|-----|-----|
| `appsettings.json` المتتبَّع | `Enabled=false` · `Provider=Fake` | **بلا تغيير** — نفس القيم (مُحقَّق بعد التشغيل) |
| قاعدة `esp32_security_fcm_prod` | غير موجودة | **موجودة** — 3 Migrations مُطبَّقة (`InitialCreate`, `UsersFullNameCheckAndSoftDeleteUniqueness`, `AuthSessionsAndRefreshHistory`) |
| سكربت تشغيل prod (خارج Git) | غير موجود | `C:\Users\Osama\Desktop\Secrets\smartSecurity\firebase\production\run-backend-fcm-prod.ps1` + `stop-notes.txt` |
| جلسة prod محلية | غير مفعّلة | إقلاع ناجح — `Fcm:Enabled=true` · `Provider=Firebase` · `FirebaseProjectId=smart-security-pro-fbdeb` · `/health=200 Healthy` |
| `docs/fcm/FCM-ENVIRONMENTS.md` | prod موصوف كـ "غير مفعّل" | قسم تفعيل كامل لـ prod مع تأكيد صريح أنه محلي فقط |
| `docs/fcm/fcm-remaining-tasks.md` | FCM-R-09 prod = `NOT STARTED` | FCM-R-09 prod = `READY TO CLOSE` (محلياً) |

**لم يُعدَّل أي كود Backend مصدري ولا أي ملف منشور على VPS/إنتاج.** نفس منطق `RegisterFcmProvider` العام من FCM-C-02 استوعب prod دون أي تغيير.

---

## 2) آلية المصادقة والتهيئة (prod)

1. تحقَّق `project_id` داخل ملف SA (`...\firebase\production\smart-security-pro-fbdeb-firebase-adminsdk-fbsvc-f07317a011.json`) = `smart-security-pro-fbdeb` حرفياً عبر قراءة الحقل فقط — دون طباعة `private_key`.
2. إنشاء قاعدة معزولة `esp32_security_fcm_prod` عبر `dotnet ef database update` — `migrate_exit=0`، 3 Migrations مطابقة لما طُبِّق على dev/staging.
3. إقلاع API الحي (`dotnet run --no-launch-profile` عبر السكربت المخصَّص): استمع على `http://localhost:5000`، بيئة `Development`. سطر السجل: `Fcm:Enabled=true. Worker will poll notification queue using provider Firebase.`
4. فحص السجل الكامل: لا `private_key`، لا Exception/Error. تأكَّد ظهور `esp32_security_fcm_prod` فقط كاسم قاعدة متصلة (لا قاعدة أخرى).
5. `GET /health` → `200 Healthy`.
6. **فاحص مستقل خارج عملية API** (برنامج C# صغير مؤقت، خارج المستودع، حُذف بعد الاستخدام): `GoogleCredential.GetApplicationDefault()` + `CreateScoped("firebase.messaging")` + طلب access token فعلي عبر الشبكة، ثم `FirebaseApp.Create` بـ `ProjectId=smart-security-pro-fbdeb`:
   - `GOOGLE_AUTH=OK len=1024` (طول الرمز فقط)
   - `FIREBASE_APP_INIT=OK`
7. **فاحص `dry_run` لتمييز "API غير مفعّل" عن "رمز جهاز غير صالح"** (طلب لاحق، 2026-12-02 — بديل عن التأكيد اليدوي في Console بعد حظر الوصول بسبب فرض MFA الإلزامي على الحساب): برنامج C# مؤقت آخر (حُذف بعد الاستخدام) أرسل عبر `FirebaseMessaging.SendAsync(message, dryRun: true)` رسالة إلى **رمز وهمي غير حقيقي بالكامل** (لا يصل لأي جهاز فعلي بتصميم الاختبار؛ `dry_run=true` أصلاً لا يُسلِّم أي رسالة). النتيجة لمشروع `smart-security-pro-fbdeb`:
   - `ERROR_CODE=InvalidArgument` · `HTTP_STATUS=400`
   - **معايرة:** نفس الفحص بالضبط على `smart-security-stage` (المؤكَّد "API Enabled" عبر لقطة شاشة من Google Cloud Console قبل حظر MFA) أعطى **نفس النتيجة الحرفية**: `ERROR_CODE=InvalidArgument, HTTP_STATUS=400`.
   - **الاستنتاج:** الطلب وصل فعلياً إلى خادم التحقق الخاص بـ FCM ورُفض فقط بسبب شكل الرمز الوهمي (400/InvalidArgument) — وليس برفض على مستوى بوابة الخدمة (الذي كان سيظهر كـ `PermissionDenied`/403 أو `Unavailable` لو كانت الـ API غير مفعّلة أو IAM غير كافٍ). هذا يُثبت أن **Firebase Cloud Messaging API مفعّلة فعلياً على `smart-security-pro-fbdeb`** وأن حساب الخدمة يملك صلاحية الإرسال، دون الحاجة لتأكيد Console ودون إرسال أي إشعار حقيقي لأي جهاز.
8. الإيقاف: `TaskStop` على العملية الخلفية + تأكيد توقف الاستماع على المنفذ 5000 (`curl` بعدها: `HTTP_STATUS=000` / `NOT_LISTENING`) + مسح متغيرات الجلسة موصوف في `stop-notes.txt`.

---

## 3) نتائج الفحوص الفعلية

| الفحص | النتيجة |
|-------|---------|
| تطابق `project_id` في ملف SA prod مع `smart-security-pro-fbdeb` | **VERIFIED** (قراءة الحقل فقط) |
| `dotnet ef database update` على `esp32_security_fcm_prod` | **نجح** — `migrate_exit=0` |
| إقلاع API مع `Fcm:Provider=Firebase` + `Fcm:Enabled=true` لـ prod | **نجح** — بلا استثناء |
| `GET /health` | **200 Healthy** |
| فحص السجل الكامل لتسريب أسرار (`private_key`, Exception, error, fail) | **SECRET_LEAK=NO** |
| اسم القاعدة الوحيد الظاهر في السجل | `esp32_security_fcm_prod` فقط (لا `esp32_security` ولا `esp32_security_fcm_dev`/`_staging`) |
| فاحص OAuth مستقل (`firebase.messaging` scope) لمشروع prod | **GOOGLE_AUTH=OK** (طول رمز فقط) |
| `FirebaseApp.Create` لمشروع `smart-security-pro-fbdeb` (فاحص مستقل) | **FIREBASE_APP_INIT=OK** |
| فاحص `dry_run` برمز وهمي — تمييز "API غير مفعّل" عن "رمز غير صالح" | **`InvalidArgument`/400** — مطابق تماماً لمعايرة `smart-security-stage` المؤكَّدة Enabled عبر Console؛ يُثبت أن FCM API مفعّلة فعلياً على prod وIAM كافٍ للإرسال |
| `appsettings.json` المتتبَّع بعد كل العمليات | **بلا تغيير** |
| إيقاف العملية والتأكد من عدم استمرار الاستماع | **VERIFIED** |
| نشر أي شيء على VPS/إنتاج فعلي | **لم يحدث** — لا اتصال خارج `localhost` |

---

## 4) ما أُثبت / ما لم يُثبت

| البند | الحكم |
|-------|--------|
| تسجيل Firebase مع ADC صالح لمشروع prod | **VERIFIED** |
| عزل قاعدة بيانات مستقلة باسم `esp32_security_fcm_prod` | **VERIFIED** |
| عدم مساس/نسخ من أي قاعدة أخرى (dev/staging/الأصلية) | **VERIFIED** |
| إبقاء Fake في Git والاختبارات الآلية | **VERIFIED** (`appsettings.json` بلا تغيير) |
| مصادقة Google لصلاحية `firebase.messaging` لمشروع prod | **VERIFIED** (فاحص مستقل، بلا طباعة رمز) |
| تفعيل FCM HTTP v1 كقدرة منتج فعلية لمشروع prod | **VERIFIED بالدليل غير المباشر** — فاحص `dry_run` برمز وهمي أعطى `InvalidArgument/400` (نفس معايرة staging المؤكَّدة Enabled عبر Console)، لا `PermissionDenied/403`. **لم يُتحقَّق بصرياً عبر Console** بسبب حظر MFA الإلزامي على الحساب — لكن الدليل الفني يغطي نفس السؤال (هل الـ API مفعّلة وقابلة للاستدعاء فعلياً) بقوة معادلة أو أعلى |
| تسليم إشعار لجهاز / token حقيقي على prod | **NOT VERIFIED** (مؤجّل عمداً — لا اختلاق token) |
| نشر VPS / إنتاج فعلي | **لم يُطلَب ولم يُنفَّذ** — هذا التفعيل محلي فقط |
| عدم تسريب أسرار في سجلات الإقلاع | **VERIFIED** |

---

## 5) أعمال مؤجّلة / خارج النطاق

- **نشر VPS/إنتاج فعلي** — خارج نطاق هذا التفويض كلياً؛ يتطلب قراراً ونطاقاً منفصلين تماماً عن تفعيل Backend المحلي، ومراجعة `ops` قبل أي خطوة (منع الانزلاق من "تفعيل محلي" إلى "نشر" بدون طلب صريح لاحق).
- تأكيد بصري مباشر عبر Google Cloud Console أن Firebase Cloud Messaging API مفعّل على `smart-security-pro-fbdeb` — **تعذَّر** لأن Google Cloud حظر وصول حساب المالك اعتباراً من 2026-11-21 بسبب عدم تفعيل 2-Step Verification (MFA) الإلزامي؛ تفعيل MFA قرار أمان على الحساب الشخصي للمالك ولم يُنفَّذ نيابة عنه. **عُوِّض عن هذا التأكيد بدليل فني مباشر (فاحص `dry_run`)** — انظر القسم 2 والقسم 3 أعلاه.
- إرسال/استقبال إشعار حقيقي بجهاز/token فعلي على prod — يبقى غير مُنفَّذ (الفاحص الجديد استخدم رمزاً وهمياً بالكامل عمداً، `dry_run=true`، ولم يصل لأي جهاز).
- أي تعديل على IAM لحساب الخدمة — لم يُنفَّذ ولم يُطلَب.

---

## 6) شروط القبول

| الشرط | الحالة |
|-------|--------|
| تفويض صريح منفصل لـ prod قبل أي تفعيل | **محقَّق** ("فعّل prod أيضاً" — تابع لتفويض staging الصريح) |
| استخدام مشروع/SA لـ prod فقط (لا خلط مع dev/staging) | **محقَّق** |
| قاعدة بيانات معزولة باسم مستقل (`esp32_security_fcm_prod`) + Migrations | **محقَّق** |
| عدم نسخ بيانات مستخدمين/Tokens من قواعد أخرى | **محقَّق** |
| إقلاع Backend بالمزوّد الحقيقي على prod | **محقَّق** |
| `GET /health` يعمل | **محقَّق** (200 Healthy) |
| مصادقة Google بلا تسريب أسرار | **محقَّق** |
| الإبقاء على `Fake`/`Enabled=false` في الملفات المتتبَّعة (Git) | **محقَّق** |
| عدم اختلاق إرسال/استقبال فعلي أو token جهاز | **محقَّق** (لا ادّعاء) |
| عدم الانزلاق إلى نشر VPS/إنتاج فعلي | **محقَّق** — لم يُنفَّذ ولم يُقترح |
| توثيق التشغيل/الإيقاف لبيئة prod | **محقَّق** (`FCM-ENVIRONMENTS.md` + `stop-notes.txt`) |

---

## 7) الحكم

**READY TO CLOSE** لبند **prod (محلياً)** من **FCM-R-09** وفق التفويض الصريح الممنوح ("فعّل prod أيضاً"، 2026-12-02، تابع لـ `APPROVE FCM-R-09: staging`). **بندا staging وprod كلاهما الآن مفعَّلان محلياً وموثَّقان**، بما في ذلك تأكيد فعلي (مباشر لـ staging عبر Console، وغير مباشر بدليل فني معايَر لـ prod عبر فاحص `dry_run`) أن Firebase Cloud Messaging API تعمل فعلياً لكلا المشروعين؛ لا يغيّر ذلك عدّادي النظام (50) أو مرحلة FCM (7)، ولا يُعتبر النظام جاهزاً للإنتاج الفعلي — ذلك يتطلب نشر VPS منفصلاً لم يُطلَب ولم يُنفَّذ، ويبقى خارج نطاق هذا البند تماماً.
