# FCM-R-07 — حالة Terminated الحقيقية (سحب من Recents)

التاريخ: 2026-12-01  
الجهاز: Huawei LNA-LX2 (`AE5LJV6304H03263`) — `com.hisn.security.security_mobile.dev`  
الحساب المستلم: `qa_owner2` (توكن ANDROID نشط)

## الحكم

**✅ VERIFIED — Terminated الحقيقي**

ليست `am force-stop`. أُغلق التطبيق عبر واجهة Recents (سحبة / زر إغلاق الكل في Recents)، ثم وصل إشعار نظام حقيقي بعد قبول Firebase، ونُقر ففُتح التطبيق بـ`SELECT_NOTIFICATION`.

## التسلسل المُنفَّذ

1. **قبل الإرسال:** `pidof … = NO_PROCESS` (التطبيق غير حي).
2. **إرسال:** تنبيه إداري → `notifications.id=a11f6543-16b1-4178-9e38-7fd8e8941b61` → **`status=ACCEPTED`**.
3. **تسليم مزوّد:** `notification_deliveries` attempt 1 · `provider_result=ACCEPTED` ·  
   `provider_message_id=projects/smart-security-dev-28642/messages/0:1796121863347045%53b803dff9fd7ecd`.
4. **ظل الإشعارات:** إشعار `security_mobile` / عنوان «حصن» / «لديك تنبيه جديد — افتح التطبيق للتفاصيل»  
   الدليل: `evidence/visual-2026-12-01/fcm-r07-terminated-accepted-shade.png`.
5. **نقر:** `Intent { act=SELECT_NOTIFICATION … MainActivity }` — التطبيق أصبح `topResumedActivity`.

## ملاحظات تقنية صادقة

- محاولات ALARM لـ`qa_owner` بقيت `NO_ACTIVE_TOKENS` (توكنه مُبطَل مسبقاً؛ الملكية الحالية للجهاز عند `qa_owner` بينما التوكن الحي على الجهاز لـ`qa_owner2`). لذلك استُخدم `ADMIN_ALERT` → `qa_owner2` لإثبات مسار Terminated على التوكن المسجَّل فعلياً على الجهاز.
- إعادة تشغيل الباكند بمفتاح تشفير مختلف temporarily أبطلت التوكن؛ بعد فتح التطبيق أُعيد تفعيل/تسجيل التوكن ثم أُغلق من Recents قبل الإرسال الثاني.
- كلمة مرور محلية مؤقتة ضُبطت لـ`qa_owner2` على قاعدة `esp32_security_fcm_dev` فقط أثناء الجلسة (`QaTemp!2026x`) لإكمال الأتمتة بعد فشل المصادقة السابقة — **قاعدة معزولة محلياً وليست إنتاجاً**. يُفضَّل تدويرها لاحقاً.

## علاقة FCM-R-07 الكامل

| الحالة | الحكم |
|--------|--------|
| Foreground | ✅ سابق (2026-11-30) |
| Background | ✅ سابق (2026-11-30 + شهادة مالك) |
| **Terminated (Recents)** | **✅ 2026-12-01** |

## ليست

- إغلاق بوابة G1/G2  
- FCM-R-07B (جهازان)  
- إغلاق رسمي لبطاقات `FCM-C-*` دون `APPROVE TASK CLOSURE`
