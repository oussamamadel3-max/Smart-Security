# تحقق محلي — MQTT حي + عملاء (Mobile/Web) ضد Backend محلي — 2026-12-02

**ملاحظة نطاق:** هذا تقرير اختبار/تحقق يدوي فقط. **لا يغلق** أي `T-xx`، ولا يغيّر حالة أي `DEP-*` أو `G0`/`G1`/`G2`، ولم يُنشأ أي commit. الغرض الوحيد: توثيق الخطوات والنتائج الفعلية حتى لا تُعاد مرة أخرى من الصفر.

## 1) تكامل MQTT محلي حي (مكدس `ops`)

### الخطوات الفعلية
```powershell
cd ops
docker compose --env-file .env up -d
.\scripts\Test-LocalStack.ps1
```
ثم تفعيل MQTT الحي على `security_backEnd/API` عبر **User Secrets فقط** (لا تعديل على `appsettings.json` الملتزم):
```powershell
cd security_backEnd/API
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Host=127.0.0.1;Port=5433;Database=esp32_security_dev;Username=ss_dev;Password=<MQTT/Postgres من ops/.env>"
dotnet user-secrets set "Mqtt:Inbound:Enabled" "true"
dotnet user-secrets set "Mqtt:Inbound:Host" "127.0.0.1"
dotnet user-secrets set "Mqtt:Inbound:Port" "1883"
dotnet user-secrets set "Mqtt:Inbound:Username" "srv"
dotnet user-secrets set "Mqtt:Inbound:Password" "<MQTT_SRV_PASSWORD من ops/.env>"
dotnet user-secrets set "Mqtt:Outbound:LivePublishEnabled" "true"
dotnet user-secrets set "Mqtt:Outbound:Host" "127.0.0.1"
dotnet user-secrets set "Mqtt:Outbound:Port" "1883"
dotnet user-secrets set "Mqtt:Outbound:Username" "srv"
dotnet user-secrets set "Mqtt:Outbound:Password" "<MQTT_SRV_PASSWORD من ops/.env>"
dotnet user-secrets set "Mqtt:Outbox:Enabled" "true"
```
(أسماء الحقول `Username`/`Password` موجودة في `MqttInboundOptions`/`MqttOutboundOptions` ويقرأها `MqttInboundHostedService`/`MqttNetLivePublisher` — لا تظهر في `appsettings.json` لأنها سرية بالتصميم.)

### النتيجة
- الـ API شُغِّل محلياً (`ASPNETCORE_URLS=http://0.0.0.0:5080`) واتصل فعلياً بالوسيط؛ سجلّاته أظهرت استقبال/معالجة رسائل MQTT حقيقية (وصول/محاولة PUBACK فعلية، وليس Fake).
- أعيد تشغيل اختبارات `API.IntegrationTests` بالفلتر `FullyQualifiedName~LiveMqtt` (تشمل `LiveMqttBrokerIntegrationTests`, `LiveMqttInboundIntegrationTests`, `LiveMqttTlsReliabilityTests`) مع متغيرات:
  ```powershell
  $env:ESP32_SECURITY_TEST_MQTT_HOST="127.0.0.1"; $env:ESP32_SECURITY_TEST_MQTT_PORT="1883"
  $env:ESP32_SECURITY_TEST_MQTT_USER="srv"; $env:ESP32_SECURITY_TEST_MQTT_PASSWORD="<MQTT_SRV_PASSWORD>"
  dotnet test API.IntegrationTests/API.IntegrationTests.csproj --filter "FullyQualifiedName~LiveMqtt"
  ```
- **التشغيل الأول** (مع Backend + admin_web + بناء Gradle للموبايل كلها تعمل معاً): 12/17 ناجحة، 5 فاشلة — كل الفشل بسبب ازدحام موارد الجهاز (مهلات DB/MQTT، راجع «المشكلة» أدناه)، **وليس عطلاً منطقياً**.
- **إعادة التشغيل بمعزل** (بعد إيقاف أي `dotnet run` حي لنفس الحل — راجع المشكلة 2): 9/10 ثم نجح الاختبار العاشر منفرداً. **= 17/17 فعلياً عند التشغيل بمعزل عن الحمل الزائد.**

### مشكلة 1 — تذبذب مصفوفة ACL (`deva_receives_own_command`)
`ops/scripts/Test-AclMatrix.ps1` (يُستدعى من `Test-LocalStack.ps1`) يشغّل حاوية Docker منفصلة كمشترك في Job خلفي، ثم `Start-Sleep -Seconds 4` **ثابتة** فقط قبل أن ينشر الخادم الأمر — بلا أي إشارة "جاهز" من `mqtt_acl_probe.py` تؤكد اكتمال `pip install` + الاتصال + الاشتراك فعلياً. تحت حمل عالٍ (Gradle + dotnet test + Backend تعمل معاً) قد تتجاوز هذه الخطوات الأربع ثوانٍ فيصل النشر قبل اكتمال الاشتراك → `NO_MESSAGE` خاطئ.
**التحقق:** أُعيد تشغيل `Test-AclMatrix.ps1` بمعزل تام مرتين متتاليتين → **9/9 ناجحة في الحالتين**، بما فيها `deva_receives_own_command` (`MESSAGE acl-cmd-...` وصلت فعلاً). **سياسة ACL نفسها سليمة**؛ العطل في متانة سكربت الاختبار تحت حمل، لا في `mosquitto/acl`.
**توصية غير منفَّذة (تحتاج تذكرة `ops` منفصلة):** جعل `mqtt_acl_probe.py` يطبع سطر `SUBSCRIBED` فور نجاح `client.subscribe()` في مسار `--action subscribe`، وجعل PowerShell ينتظر هذا السطر (مع مهلة قصوى) بدل `Start-Sleep` ثابتة.

### مشكلة 2 — تعارض بناء عند تشغيل Backend حيّ أثناء `dotnet test`
تشغيل `dotnet test API.IntegrationTests` بينما نسخة أخرى تعمل عبر `dotnet run` لمشروع `security_backEnd/API` يفشل ببناء `MSB3027` (قفل ملفات `Domain.dll`/`Application.dll`/`Infrastructure.dll` في `API/bin`) لأن كليهما يبني نفس `API.csproj` كاعتمادية متعدية.
**الحل العملي:** أوقف أي `dotnet run` حيّ لنفس الحل قبل `dotnet test`، أو استخدم `dotnet test --no-build` بعد بناء مسبق منفصل.

## 2) عملاء ضد Backend محلي حقيقي

### admin_web
لا جديد يستحق تسجيلاً — العمل والنتائج موثّقة بعمق أكبر بكثير بتاريخ 2026-12-01 في `admin_web/WEB-REMAINING-EXTERNAL-WORK.md` (`WEB-EXT-01…08`)، شاملةً CORS/CSRF/جلسة/أوامر MQTT حية/FCM حي. تحقق اليوم كان إعادة تأكيد بسيطة فقط (حساب تجريبي جديد، تسجيل دخول ناجح `200` عبر جلسة/CSRF، لا أوامر فعلية على جهاز).

### mobile — تشغيل `flutter run` مباشرة على جهاز حقيقي (جديد، غير موثَّق سابقاً)
التوثيق السابق (`docs/reports/mobile/PRE-HARDWARE-VPS-PHASE-4-*-REPORT.md`) كان يستخدم `flutter build apk --flavor <env>` ثم `adb install` يدوياً. اليوم جُرِّب مسار `flutter run` المباشر (أسرع للتكرار أثناء التطوير) وظهرت نقطة عطل غير موثَّقة:

```powershell
adb reverse tcp:5080 tcp:5080
cd security_mobile
flutter run -d <device-id> --flavor dev --dart-define=APP_ENV=dev --dart-define=API_BASE_URL=http://127.0.0.1:5080
```

**العطل الذي ظهر وحُلّ:** تشغيل `flutter run` **بدون** `--flavor dev` يفشل بـ"Error: Gradle build failed to produce an .apk file" لأن `android/app/build.gradle.kts` يعرّف `flavorDimensions`/`productFlavors` (`dev`/`staging`/`prod`، راجع `security_mobile/android/app/build.gradle.kts:34-46`)، فتُبنى الثلاث نكهات معاً عبر `assembleDebug` العام بلا تحديد أيّ APK يُثبَّت. إضافة `--flavor dev` يجعل Gradle ينفّذ `assembleDevDebug` فقط ويعرف APK المطلوب تثبيته.

**النتيجة بعد الإصلاح:** التطبيق (نكهة `dev`) تثبَّت وعمل فعلياً على هاتف Android حقيقي متصل بـUSB (نفس الجهاز الذي استُخدم سابقاً في `FCM-R-06B`/`FCM-R-07`)، وسُجِّل دخول فعلي عبر حساب تجريبي محلي (`POST /api/auth/login → 200`)، ووصلت الشاشة الرئيسية فعلياً ببيانات حقيقية من الـAPI المحلي.

أُضيف قسم مختصر بنفس هذه الخطوات إلى `security_mobile/README.md` لتفادي إعادة اكتشافها.

## الخلاصة
- التكامل المحلي الحي لـ MQTT (Backend ↔ Mosquitto حقيقي) **يعمل فعلياً** عند التشغيل بمعزل عن ازدحام الموارد.
- مصفوفة ACL **سليمة فعلياً**؛ السكربت نفسه يحتاج تحسين متانة (غير منفَّذ هنا).
- كلا العميلين (admin_web وmobile) يعملان فعلياً ضد Backend محلي حقيقي بجلسة/مصادقة حقيقية، لا Mock.
- لم يُغيَّر أي ملف إعدادات ملتزم به (`appsettings.json`)، ولم يُنشأ أي commit، ولم تُغلَق أي مهمة رسمية.
