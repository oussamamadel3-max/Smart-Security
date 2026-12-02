# WEB-EXT-01 / WEB-EXT-02 — HTTPS محلي (بدون VPS)

| الحقل | القيمة |
|--------|--------|
| التاريخ | 2026-12-02 |
| الحكم | **VERIFIED على HTTPS محلي** |
| العنوان | `https://localhost:8443/` (same-origin) |
| البروكسي | `ops/scripts/local-https-web-proxy.py` + شهادة `dotnet dev-certs` |
| API | `http://127.0.0.1:5080` خلف البروكسي |
| الحساب | `lab_admin` على `esp32_security_dev` (5433) — أُعيدت كلمة المرور مؤقتاً للاختبار |

## ما أُثبت

### Secure cookies (سبب فشل HTTP السابق)
بعد `POST /api/auth/login` مع `refreshDelivery=cookie` و`Origin: https://localhost:8443`:

- `Set-Cookie: esp32_rt=…; path=/api/auth; secure; httponly; samesite=lax`
- `Set-Cookie: esp32_csrf=…; path=/; secure; samesite=lax`
- المتصفح خزّن الاثنين (`secure=true`)

### WEB-EXT-02 — استعادة بعد Reload
1. تسجيل دخول cookie-channel في متصفح حقيقي (Playwright) على الأصل نفسه.
2. Reload / إعادة فتح الصفحة.
3. `POST /api/auth/refresh` مع كوكي HttpOnly + رأس `X-CSRF-TOKEN` من كوكي CSRF → **200** + `refreshChannel=COOKIE` + access جديد.

هذا هو مسار `restoreSession()` في Flutter Web (كوكي CSRF مقروءة + refresh).

### WEB-EXT-01 — CSRF
| الحالة | النتيجة |
|--------|---------|
| Refresh بلا `X-CSRF-TOKEN` | **401** |
| Refresh بـ CSRF خاطئ | **401** |
| Refresh بـ CSRF صحيح + Origin مسموح | **200** |
| CORS Origin مسموح (سابقاً + هنا) | `Access-Control-Allow-Origin: https://localhost:8443` + Credentials |

## حدود صريحة

- هذا **مختبر محلي TLS** — **لا** يستبدل `DEP-OPS-03` (مضيف staging عام + شهادة عامة + H1–H7 على نطاق مستأجر).
- أتمتة حقول Flutter UI مباشرة كانت غير موثوقة (semantics/canvas)؛ الإثبات تم عبر متصفح حقيقي + نفس عقود الكوكي/CSRF/Reload التي يعتمدها العميل.
- كلمة مرور `lab_admin` أُعيدت مؤقتاً — يُفضَّل تدويرها بعد الجلسة.

## ملفات مساعدة

- `ops/scripts/local-https-web-proxy.py`
- أدلة: `docs/reports/web/evidence/visual-2026-12-01/webext-https-*.png`
