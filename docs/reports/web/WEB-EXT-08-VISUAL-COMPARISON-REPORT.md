# WEB-EXT-08 — مقارنة بصرية `design/index.html` ↔ `admin_web`

التاريخ: 2026-12-01  
المرجع التصميمي: `design/index.html` (مخدوم محلياً على `http://127.0.0.1:8100/`)  
المبني: `admin_web/build/web` (مخدوم على `http://127.0.0.1:8099/`)  
أدلة جديدة: `docs/reports/web/evidence/visual-2026-12-01/`  
أدلة سابقة مستخدمة: `docs/reports/web/evidence/{release,owner,admin}/`

## الحكم

**Visual Fidelity: MATCH WITH DOCUMENTED DIFFERENCES — NOT PIXEL-PERFECT**  
**Functional Acceptance: خارج نطاق هذا البند** (WEB-EXT-06 سبق وأغلق الجولة التفاعلية)

شرط القبول الأصلي: «فروقات التخطيط موثّقة بعد اللقطات، بلا ادّعاء تطابق بكسل» → **مُستوفًى**.

## مصفوفة الشاشات

| شاشة | مرجع التصميم | Flutter Web | ملاحظات فروقات |
|------|--------------|-------------|----------------|
| تسجيل الدخول | `visual-2026-12-01/design-owner-login.png` + `evidence/release/design-login.png` | `flutter-web-login-1280.png` + `evidence/release/release-login.png` + `evidence/owner/owner-login.png` | التصميم يملأ `ahmad@example.test` ويعرض «تسجيل الدخول (تجريبي)» + شريط أدوار؛ الإنتاج: حقول فارغة + «اسم المستخدم» بدل البريد + تذييل بيئة (`Access`/`Refresh Cookie`) — فرق متعمّد (لا نقل سلوك تجريبي) |
| لوحة المالك | `design-owner-dashboard-*.png` | `evidence/owner/owner-devices.png` (معاينة سابقة) | نفس بطاقات المقاييس/الأجهزة/النشاط؛ Flutter يستخدم شريط علوي + درج بدل الشريط الجانبي الثابت في التصميم على سطح المكتب |
| تفاصيل الجهاز (مالك) | `design-owner-device-detail.png` | أدلة أوامر حية ضمن WEB-EXT-06 (جلسة سابقة) | Hero داكن + صف أوامر ARM/DISARM موجودان في التصميم والمالك؛ الأدمن بلا أوامر تشغيل (متعمد) |
| لوحة الإدارة | `design-admin-dashboard.png` | `evidence/admin/admin-dashboard.png` | مقاييس متقاربة؛ Flutter يعرض «ربط معلّق» بدل بعض بطاقات التصميم؛ زر «تسجيل جهاز» متوافق |
| تفاصيل جهاز إدارية | تصميم `adminDeviceDetail` | `evidence/admin/admin-device-detail.png` | Flutter يصرّح صراحة «بلا أزرار تسليح أو كتم» — متوافق مع قاعدة الأدمن |
| السجلات الإدارية | `design-admin-audit.png` | `evidence/admin/admin-audit.png` | جدول بحث/تصفية في Flutter أغنى؛ أعمدة معرفات API حقيقية بدل صفوف تجريبية |
| عرض ضيق / شريط | لقطات 2026-12-01 في لوحة المتصفح | `evidence/owner/owner-devices-narrow.png` | عند الضيق يتحول تصميم الـsidebar إلى شريط علوي أفقي؛ Flutter يعتمد hamburger — فرق تخطيط مقبول |

## فروقات متعمّدة (ليست عيوباً)

1. لا شريط تبديل أدوار Owner/Admin/Mobile داخل تطبيق الإنتاج (التصميم نموذج متعدد الأدوار في صفحة واحدة).
2. لا بيانات تجريبية مملوءة مسبقاً في نموذج الدخول.
3. شريط جانبي ثابت في التصميم على سطح المكتب مقابل AppBar + Drawer في Flutter.
4. أيقونات التصميم رموز نصية؛ Flutter يستخدم أيقونات Material متسقة مع التطبيق.

## ما لم يُعاد التقاطه حياً في هذه الجلسة

- تسجيل دخول Flutter مصادق حيّ بعد الدخول: كلمة مرور حسابات `qa_*` غير متاحة لهذه الجلسة (محاولة API بـ`Passw0rd!x` → 401). اعتمدنا أدلة الجلسات السابقة الموثّقة + شاشة الدخول الحية من `build/web`.
- لا ادّعاء تطابق بكسل.

## الحكم النهائي للبند

**WEB-EXT-08 → مكتمل توثيقياً** وفق شرط القبول (فروقات موثّقة + لقطات).  
ليست جاهزية إنتاج ولا إغلاق بوابة.
