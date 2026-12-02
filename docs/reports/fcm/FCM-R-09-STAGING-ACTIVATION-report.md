# تقرير FCM-R-09 — تفعيل Firebase حي لـ staging (Backend، محلياً)

| الحقل | القيمة |
|--------|--------|
| المهمة | **FCM-R-09** (ملف مستقل `docs/fcm/fcm-remaining-tasks.md` — لا يُحسب ضمن عدّاد النظام 50 ولا عدّاد FCM 7) |
| التاريخ | 2026-12-02 |
| التفويض | المالك، داخل المحادثة: `APPROVE FCM-R-09: staging` — **staging فقط**، لا prod |
| الحالة | **READY TO CLOSE (staging)** — بانتظار `APPROVE TASK CLOSURE: FCM-R-09 (staging)` إن رغب المالك بإغلاق البند رسمياً |
| النطاق | Backend فقط · بيئة **staging** · مشروع `smart-security-stage` |
| لم يُنفَّذ | prod (لا تفويض) · إرسال/استقبال إشعار حي بجهاز · Flutter/Web/ESP · Commit/Push |

مرجع نمط التنفيذ: `FCM-C-02-report.md` و`FCM-C-02-supplement-report.md` (نفس آلية العزل لـ dev، مُكرَّرة هنا لـ staging بتفويض مستقل كما يتطلب `FCM-R-09`).

---

## 1) عقبة بيئة سابقة اكتُشفت وأُصلحت أثناء التنفيذ

قبل أي عمل متعلق بـ Firebase، فشل أي اتصال بقاعدة بيانات (`dotnet ef` / إقلاع API) بالخطأ:

```
28P01: password authentication failed for user "postgres"
```

**التشخيص:** الاتصال المخزَّن في User Secrets (`esp32-security-backend-api`) يستهدف `localhost:5432` بمستخدم `postgres` — وهذا منفذ خدمة **PostgreSQL أصلية (Windows Service: `postgresql-x64-18`)**، وليس حاوية Docker (`smartsecurity-postgres` في `ops/docker-compose.yml` تُصدِّر على **5433** بمستخدم/قاعدة مختلفين تماماً — `ss_dev` / `esp32_security_dev` — لا صلة لها بالخطأ). كلمة المرور المخزَّنة سابقاً لم تعد تطابق تثبيت PostgreSQL 18 الحالي.

**الإصلاح:** المالك زوَّد كلمة المرور الصحيحة الحالية داخل المحادثة. أُعيد كتابة `ConnectionStrings:DefaultConnection` في User Secrets مباشرة (قراءة/تعديل/حفظ JSON برمجياً، دون طباعة القيمة في أي سجل أو ناتج أداة). تحقَّق الاتصال بعدها عبر `dotnet ef dbcontext info` بنجاح (`Database name: esp32_security`، `Data source: tcp://localhost:5432`).

هذا الإصلاح خارج نطاق FCM لكنه كان مانعاً فعلياً لتنفيذ أي خطوة لاحقة؛ وثِّق هنا لأنه غيَّر حالة بيئة محلية مشتركة (User Secrets) يعتمد عليها كل عمل Backend المحلي، لا فقط FCM-R-09.

---

## 2) قبل / بعد (staging)

| البند | قبل | بعد |
|-------|-----|-----|
| `appsettings.json` المتتبَّع | `Enabled=false` · `Provider=Fake` | **بلا تغيير** — نفس القيم (مُحقَّق بعد التشغيل) |
| قاعدة `esp32_security_fcm_staging` | غير موجودة | **موجودة** — 3 Migrations مُطبَّقة (`InitialCreate`, `UsersFullNameCheckAndSoftDeleteUniqueness`, `AuthSessionsAndRefreshHistory`) |
| سكربت تشغيل staging (خارج Git) | غير موجود | `C:\Users\Osama\Desktop\Secrets\smartSecurity\firebase\staging\run-backend-fcm-staging.ps1` + `stop-notes.txt` |
| جلسة staging محلية | غير مفعّلة | إقلاع ناجح — `Fcm:Enabled=true` · `Provider=Firebase` · `FirebaseProjectId=smart-security-stage` · `/health=200 Healthy` |
| `docs/fcm/FCM-ENVIRONMENTS.md` | staging موصوف كـ "غير مفعّل" فقط | قسم تفعيل كامل لـ staging + فصل صريح لحالة prod |
| `docs/fcm/fcm-remaining-tasks.md` | FCM-R-09 = `NOT STARTED` | FCM-R-09 staging = `READY TO CLOSE`، prod يبقى `NOT STARTED` |
| User Secrets (`esp32-security-backend-api`) | `ConnectionStrings:DefaultConnection` بكلمة مرور غير متطابقة مع PostgreSQL 18 الحالي | كلمة المرور مُصحَّحة (قيمة غير معروضة) |

**لم يُعدَّل أي كود Backend مصدري.** آلية `RegisterFcmProvider` / `EnsureFirebaseProjectIdConfigured` / `EnsureCredentialFileMatchesFirebaseProject` في `Infrastructure/InfrastructureServiceRegistration.cs` كانت مكتوبة بشكل عام (غير مرتبطة بمشروع dev فقط) منذ FCM-C-02، فاستوعبت staging دون أي تغيير — **مُحقَّق بالقراءة المباشرة للكود قبل التنفيذ**.

---

## 3) آلية المصادقة والتهيئة (staging)

1. `GOOGLE_APPLICATION_CREDENTIALS` → ملف SA لمشروع `smart-security-stage` (`...\firebase\staging\smart-security-stage-firebase-adminsdk-fbsvc-19f43d5323.json`) — تحقَّق `project_id` داخله = `smart-security-stage` حرفياً عبر قراءة الحقل فقط (دون طباعة `private_key`) قبل أي تشغيل.
2. `TryProbeApplicationDefaultCredentials()` (الكود الموجود، غير مُعدَّل) يُستدعى أثناء `RegisterFcmProvider` عند الإقلاع — نجح ضمنياً لأن الإقلاع لم يرمِ `InvalidOperationException` وظهر سطر `Fcm:Enabled=true` في السجل.
3. **فاحص مستقل خارج عملية API** (برنامج C# صغير مؤقت، خارج المستودع وخارج Git، حُذف بعد الاستخدام): نفّذ `GoogleCredential.GetApplicationDefault()` + `CreateScoped("firebase.messaging")` + طلب access token فعلي عبر الشبكة، ثم `FirebaseApp.Create` بـ `ProjectId=smart-security-stage`. النتيجة:
   - `GOOGLE_AUTH=OK len=1024` (طول الرمز فقط — لم يُطبع الرمز نفسه)
   - `FIREBASE_APP_INIT=OK`
4. إقلاع API الحي (`dotnet run --no-launch-profile` عبر السكربت): استمع على `http://localhost:5000`، بيئة `Development`، `Content root: .../security_backEnd/API`.
5. العامل `FcmNotificationHostedService` استطلع طابور `esp32_security_fcm_staging` الفارغ مراراً: `SaveChanges completed ... with 0 entities written` في كل مرة — **لا محاولة Send فعلية**، لأن التهيئة الفعلية لـ `FirebaseApp` داخل المزوّد كسولة حتى أول `SendAsync` ولم يُستدعَ لعدم وجود عناصر طابور.
6. الإيقاف: إنهاء العملية (`TaskStop` على المهمة الخلفية) + تأكيد توقف الاستماع على المنفذ 5000 (`netstat` بعده: لا listener، فقط `TIME_WAIT`) + مسح متغيرات الجلسة موصوف في `stop-notes.txt`.

---

## 4) نتائج الفحوص الفعلية

| الفحص | النتيجة |
|-------|---------|
| تطابق `project_id` في ملف SA staging مع `smart-security-stage` | **VERIFIED** (قراءة الحقل فقط) |
| `dotnet ef database update` على `esp32_security_fcm_staging` | **نجح** — `migrate_exit=0`، 3 Migrations مطبَّقة |
| إقلاع API مع `Fcm:Provider=Firebase` + `Fcm:Enabled=true` لـ staging | **نجح** — بلا استثناء، سطر السجل: `Fcm:Enabled=true. Worker will poll notification queue using provider Firebase.` |
| `GET /health` | **200 Healthy** |
| فحص السجل الكامل لتسريب أسرار (`private_key`, Exception, error, fail) | **SECRET_LEAK=NO** — لا نتائج |
| طابور `esp32_security_fcm_staging` أثناء الجلسة | **فارغ** — `0 entities written` في كل استطلاع، لا `SendAsync` |
| فاحص OAuth مستقل (`firebase.messaging` scope) لمشروع staging | **GOOGLE_AUTH=OK** (طول رمز فقط) |
| `FirebaseApp.Create` لمشروع `smart-security-stage` (فاحص مستقل) | **FIREBASE_APP_INIT=OK** |
| `appsettings.json` المتتبَّع بعد كل العمليات | **بلا تغيير** — `Enabled=false` / `Provider=Fake` (تحقَّق عبر `git status`/`git diff` — لا فرق) |
| ملفات Backend الأخرى في `git status` | **بلا تغيير من هذا العمل** — الملفات المعدَّلة ظاهرة في `git status` سابقة لهذه المهمة وغير متعلقة بـ FCM-R-09 |
| تسريب بيانات بين البيئات (dev/staging/prod) | **لا** — قاعدة staging معزولة بالاسم، SA staging فقط، لا نسخ مستخدمين/Tokens |

---

## 5) ما أُثبت / ما لم يُثبت

| البند | الحكم |
|-------|--------|
| تسجيل Firebase مع ADC صالح لمشروع staging | **VERIFIED** |
| عزل قاعدة بيانات مستقلة باسم `esp32_security_fcm_staging` | **VERIFIED** |
| عدم مساس/نسخ من `esp32_security` أو `esp32_security_fcm_dev` | **VERIFIED** (لم تُنفَّذ أي عملية نسخ) |
| إبقاء Fake في Git والاختبارات الآلية | **VERIFIED** (لم تُشغَّل اختبارات آلية جديدة ضمن هذا البند؛ `appsettings.json` بلا تغيير يضمن ذلك) |
| مصادقة Google لصلاحية `firebase.messaging` لمشروع staging | **VERIFIED** (فاحص مستقل، بلا طباعة رمز) |
| تفعيل FCM HTTP v1 في Console لمشروع staging كقدرة منتج | **NOT VERIFIED** — يحتاج تأكيد يدوي من المالك في Google Cloud Console (نفس الفجوة الموثَّقة في dev عبر FCM-C-02) |
| تسليم إشعار لجهاز / token حقيقي على staging | **NOT VERIFIED** (مؤجّل عمداً — لا اختلاق token) |
| prod | **غير مفعّل ولم يُلمَس** — لا تفويض |
| عدم تسريب أسرار في سجلات الإقلاع | **VERIFIED** |

---

## 6) أعمال مؤجّلة / خارج النطاق

- تفعيل **prod** — يحتاج تفويضاً مستقلاً منفصلاً (`APPROVE FCM-R-09: prod`)، لم يُطلب في هذه الجلسة.
- تأكيد يدوي في Google Cloud Console أن **Firebase Cloud Messaging API** مفعّل على `smart-security-stage` (لم يُتحقَّق آلياً — نفس القيد الذي واجه dev في FCM-C-02).
- إرسال/استقبال إشعار حقيقي بجهاز/token فعلي على staging — يبقى مرتبطاً بإكمال FCM-R-01…R-08 (بناء APK لكل flavor) وربط جهاز حقيقي.
- أي تعديل على IAM لحساب الخدمة — لم يُنفَّذ ولم يُطلَب.

---

## 7) شروط القبول

| الشرط | الحالة |
|-------|--------|
| تفويض صريح منفصل لـ staging قبل أي تفعيل | **محقَّق** (`APPROVE FCM-R-09: staging`) |
| استخدام مشروع/SA لـ staging فقط (لا خلط مع dev/prod) | **محقَّق** |
| قاعدة بيانات معزولة باسم مستقل (`esp32_security_fcm_staging`) + Migrations | **محقَّق** |
| عدم نسخ بيانات مستخدمين/Tokens من قواعد أخرى | **محقَّق** |
| إقلاع Backend بالمزوّد الحقيقي على staging | **محقَّق** |
| `GET /health` يعمل | **محقَّق** (200 Healthy) |
| مصادقة Google بلا تسريب أسرار | **محقَّق** |
| الإبقاء على `Fake`/`Enabled=false` في الملفات المتتبَّعة (Git) | **محقَّق** |
| عدم اختلاق إرسال/استقبال فعلي أو token جهاز | **محقَّق** (لا ادّعاء) |
| عدم لمس/تفعيل prod | **محقَّق** |
| توثيق التشغيل/الإيقاف لبيئة staging | **محقَّق** (`FCM-ENVIRONMENTS.md` + `stop-notes.txt`) |
| إصلاح عقبة بيئة (كلمة مرور Postgres) بتفويض المالك المباشر، لا تخمين | **محقَّق** |

---

## 8) الحكم

**READY TO CLOSE** لبند **staging** من **FCM-R-09** وفق التفويض المستقل الممنوح (`APPROVE FCM-R-09: staging`، 2026-12-02). بند **prod** يبقى **NOT STARTED** صريحاً — لا تفويض ولا تفعيل.

هذا الملف مستقل عن عدّادي النظام (50) ومرحلة FCM (7) ولا يغيّرهما. لا إغلاق رسمي (`[x]`) لأن `fcm-remaining-tasks.md` ليس `*-development-tasks.md` أصلاً؛ الحالة المذكورة أعلاه هي ما يُعرض في جدول الملف نفسه.

---

## 9) معلومة هندسية

فشل `dotnet ef`/إقلاع API بخطأ Postgres `28P01` لا يعني بالضرورة أن الحاوية الصحيحة متوقفة أو كلمة المرور خاطئة بشكل عشوائي — في هذا المستودع تحديداً، توجد **نسختان من Postgres تعملان معاً على أجزاء مختلفة**: Docker (`ops/docker-compose.yml`، منفذ 5433، مستخدم `ss_dev`) للمسارات المعزولة/اختبارات MQTT-Postgres الحية، وتثبيت Windows أصلي (منفذ 5432، مستخدم `postgres`) هو ما تستهدفه User Secrets الفعلية للـ API محلياً. أي تشخيص لعطل مصادقة DB يجب أولاً تحديد **أي عملية تستمع فعلياً على أي منفذ** (`netstat -ano` ثم `tasklist /FI "PID eq ..."`) قبل افتراض أن كلمة المرور المخزَّنة باتت فاسدة أو أن Docker هو المسؤول — خلطهما يُهدِر وقتاً في تصحيح الطرف الخطأ. راجع `Infrastructure/InfrastructureServiceRegistration.cs` (دوال `EnsureFirebaseProjectIdConfigured` / `EnsureCredentialFileMatchesFirebaseProject` / `TryProbeApplicationDefaultCredentials`) للتحقق من أن منطق عزل البيئات نفسه عام ولا يحتاج تعديلاً لكل بيئة جديدة.
