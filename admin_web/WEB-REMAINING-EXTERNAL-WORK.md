# أعمال خارجية متبقية — الويب

هذه البنود **ليست** مهام تطوير أصلية جديدة ولا تُحتسب ضمن الـ 50 مهمة. إغلاق `WEB-T-01`…`WEB-T-08` يغطي نطاق العميل البرمجي فقط. لا تعني هذه القائمة أن الإنتاج جاهز.

| المعرف | المهمة الأصلية | الوصف | الحكم | الاعتمادية | شرط القبول المستقبلي |
|--------|----------------|--------|--------|------------|----------------------|
| WEB-EXT-01 | WEB-T-02 | CSRF خاطئ وOrigin أجنبي وCORS+Credentials ضد Backend حي | BLOCKED / NOT VERIFIED | Backend شغّال + Origin مسموح في `Auth:Cors` | رفض الخادم مع بقاء العميل بلا حلقة Refresh |
| WEB-EXT-02 | WEB-T-02 | استعادة جلسة بعد Reload في متصفح حقيقي مع Secure Cookie | NOT VERIFIED | HTTPS/localhost وBackend | Reload يستعيد Access عبر refresh أو يعيد للدخول |
| WEB-EXT-03 | WEB-T-02 | تعطيل حساب / إبطال جلسة من الخادم يظهر في الويب | BLOCKED / NOT VERIFIED | حساب اختبار وBackend Auth | 401 بعد التعطيل ثم دخول بلا استعادة متأخرة |
| WEB-EXT-04 | WEB-T-04 | ACK حي وG1 ومسار `OWNERSHIP_SYNC` على جهاز متصل | BLOCKED | اعتماد G1 + جهاز أو محاكي بروتوكول | الحالة المؤكدة تتغير من `COMMAND_ACK` بالحالة الفعلية و`resultStateSequence` فقط |
| WEB-EXT-05 | WEB-T-05 | نقل ملكية حي يُفرّغ سجل المالك السابق على خادم متصل | NOT VERIFIED | Backend أجهزة/ملكية | المالك السابق لا يرى السجل بعد النقل حتى مع ذاكرة واجهة |
| WEB-EXT-06 | WEB-T-03…T-07 | متصفح تفاعلي ضد Backend حقيقي (جلسة، قوائم، أوامر، إدارة) | NOT VERIFIED | Backend + متصفح | المسارات الحرجة تُمارَس على API الفعلي لا على مستودعات مُحاكاة |
| WEB-EXT-07 | WEB-T-07 | تسليم FCM الحي لتنبيه إداري | BLOCKED / NOT VERIFIED | Backend T-09 بعامل إرسال حي + هاتف مسجّل | نتيجة المزوّد من إرسال حقيقي؛ الويب لا يضمّن Firebase |
| WEB-EXT-08 | WEB-T-03…T-07 | مقارنة بصرية مع `design/index.html` | PARTIAL (2026-11-18) | بيئة تصوير للمرجع والشاشة المبنية | فروقات التخطيط موثّقة بعد اللقطات، بلا ادّعاء تطابق بكسل. الدخول من `build/web` قورن في WEB-C-06. الشريط العريض وتفاصيل المالك والسجل ودرجات المتصفح ما زالت بلا لقطة كافية، لذلك البند غير مغلق |
| WEB-EXT-09 | WEB-T-05 | تقديم `build/web` من خادم ملفات ثابت في جلسة الإغلاق | **مكتمل 2026-11-18** | كان Python غير متاح عند T-05. في WEB-C-06 خدم `HttpListener` على `http://127.0.0.1:8099/` | الصفحة تُحمَّل من المخرجات المبنية. الدليل `docs/reports/web/evidence/release/release-login.png` |
| WEB-EXT-10 | INT-T-01 مراجعة Flutter | عرض `healthCode` + تأهيل pill الحماية عند `FAULT`/`UNKNOWN` (S1 UX) | **SOFTWARE COMPLETE (2026-11-29)** — `DeviceSafetyPresentation` + عرض `healthCode` وتنبيه S1 في `DeviceCard`/`DeviceDetailPage`/`AdminDeviceDetailPage` + `device_safety_ux_test.dart` PASS؛ التحقق الميداني ضمن `DEP-SAFE-01` | `DEP-SAFE-01` · سياسة عرض عميل | لا «محمي مؤكد» كاذب عند عطل/عدم يقين؛ اختبار عرض |
| WEB-EXT-11 | INT-T-01 مراجعة Flutter | الإبقاء على تغطية حراس الأوامر Web ومزامنة أي تقوية مشتركة مع Mobile R-13 | **SOFTWARE COMPLETE (2026-11-29)** — أُضيفت اختبارات `device_detail_command_guards_test.dart` المكافئة في `security_mobile` (84/84 Mobile · 122/122 Web) | حزمة مشتركة / اختبارات | لا انجراف Web↔Mobile في قواعد PENDING/202 |

## سجل البنود التي تغيّر حكمها

النص الأصلي قبل 2026-11-18 لم يُحذف من المعنى: كلا البندين كانا `NOT VERIFIED`.

- `WEB-EXT-08` كان «مقارنة بصرية مع design/index.html — NOT VERIFIED». في WEB-C-06 قورن دخول النسخة المبنية (`evidence/release/release-login.png`) مع دخول النموذج (`evidence/release/design-login.png`). الفرق المتعمّد: حقول الإنتاج فارغة واسم المستخدم، والنموذج يملأ `ahmad@example.test` ويعرض زرًا تجريبيًا وشريط أدوار. لا تطابق بكسل. البند يبقى PARTIAL لأن بقية الشاشات لم تُعايَن من `build/web`.
- `WEB-EXT-09` كان «NOT VERIFIED» لأن Python لم تكن متاحة عند WEB-T-05. في 2026-11-18 حُمّلت `admin_web/build/web` وظهرت شاشة الدخول. البند مكتمل بهذا الشرط فقط، وليس نشرًا ولا جلسة حية.

## خارج هذه القائمة أيضاً

- G0 وG1 وG2 غير مغلقة. لا أوامر/حوادث إنتاج قبل G1، ولا قبول نهائي قبل G2.
- MQTT وOutbox والعتاد وWi-Fi المحلي وFCM الهاتف تبقى في مشاريعها (`security_backEnd`، `security_esp`، `security_mobile`، `integration`، `ops`).
