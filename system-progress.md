# التقدّم العام — نظام الأمان الذكي

آخر تحديث: 2026-12-02 (إغلاق BE-T-12 — **33/50**)  
السياق العام: [`system-context.md`](./system-context.md) · قرارات مالك: [`docs/reports/integration/G0-G1-OWNER-DECISIONS-REPORT.md`](./docs/reports/integration/G0-G1-OWNER-DECISIONS-REPORT.md)

## توضيح التسميات (ملفات التخطيط)

| التسمية | أين | ماذا تحفظ | متى تُحدَّث |
|---------|-----|-----------|-------------|
| **`*-context.md`** | جذر (`system-`) + كل مشروع ببادئته | هوية، مبادئ، موانع، لقطة حالة، تبعيات | عند تغيّر النطاق أو القرار أو المهمة الجارية |
| **`*-progress.md`** | جذر (`system-`) + كل مشروع ببادئته | مؤشرات عدّ، سجل زمني، عوائق التقدّم، نقطة تحقق | عند بدء/إيقاف/إكمال عمل أو معلَم ملموس |
| **`*-current.md`** | داخل المشروع فقط | ورقة المهمة الجارية وحدها (مطلوب/قبول/تم/تحقق) | عند اختيار مهمة للتنفيذ وطوال العمل عليها |
| **`*-development-tasks.md`** | داخل المشروع فقط | قائمة كل المهام T-xx وبطاقاتها `[ ]`/`[x]` | عند إغلاق مهمة بعد القبول |
| **`*-development-plan.md`** | داخل المشروع فقط | نطاق المراحل وما يُبنى / لا يُعاد | نادراً — عند تغيّر الخطة |
| **`docs/`** | جذر (مراجع) + باك (`security_backEnd/docs`) | SRS/خطة/DB منسوخة للرجوع؛ وثائق تقنية للتنفيذ | عند اعتماد وثيقة أو ترحيل |

**قاعدة سريعة:**  
`*-context` = *أين نحن ولماذا* · `*-progress` = *كم أنجزنا ومتى* · `*-current` = *ماذا نعمل الآن بالتفصيل* · `*-development-tasks` = *قائمة الإغلاق الرسمية*.

أسماء الملفات حسب المشروع:

| مجلد | البادئة | السياق | التقدّم |
|-------|---------|--------|---------|
| _(الجذر)_ | `system-` | `system-context.md` | `system-progress.md` |
| `security_backEnd` | `backend-` | `backend-context.md` | `backend-progress.md` |
| `security_esp` | `esp-` | `esp-context.md` | `esp-progress.md` |
| `security_mobile` | `mobile-` | `mobile-context.md` | `mobile-progress.md` |
| `admin_web` | `web-` | `web-context.md` | `web-progress.md` |
| `integration` | `integration-` | `integration-context.md` | `integration-progress.md` |
| `ops` | `ops-` | `ops-context.md` | `ops-progress.md` |

## لوحة التقدّم

| مشروع | ملف التقدّم | مكتمل / الكل | الجارية | النسبة |
|--------|-------------|--------------|---------|--------|
| باك إند | [`security_backEnd/backend-progress.md`](./security_backEnd/backend-progress.md) | **8 / 13** | T-08 ✓؛ T-11 ✓؛ T-12 ✓؛ T-05/T-06/T-07 بانتظار G1؛ T-10/T-13 بلا `[x]` | **~62%** |
| ESP | [`security_esp/esp-progress.md`](./security_esp/esp-progress.md) | 0 / 9 (`[x]`) · ESP-C 6/6 · connectivity مبني | قرارات مالك مثبّتة؛ G0 NOT CLOSED؛ ESP-T-01 بلا إغلاق | 0% رسمياً |
| موبايل | [`security_mobile/mobile-progress.md`](./security_mobile/mobile-progress.md) | 8 / 8 | تسلسل عميل مكتمل | 100% |
| ويب | [`admin_web/web-progress.md`](./admin_web/web-progress.md) | 8 / 8 | لا تالية. استكمال WEB-C خارج العدّاد. الحي معلّق | 8/8؛ ليست جاهزية إنتاج |
| تكامل | [`integration/integration-progress.md`](./integration/integration-progress.md) | **4 / 6** | INT-T-01 ✓؛ INT-T-02 ✓؛ INT-T-03 ✓؛ INT-T-06 ✓؛ INT-T-04 تحضير مكتمل وإغلاق مرفوض (لا محضر G1)؛ INT-T-05 غير قابلة للإغلاق المستقل عن G2 | ~67% |
| تشغيل | [`ops/ops-progress.md`](./ops/ops-progress.md) | **5 / 6** | T-01…T-05 ✓؛ T-06 BLOCKED BY HARDWARE/FIELD | **~83%** |
| **المجموع** | — | **33 / 50** | — | **66%** |

## سجل عام (معالم فقط)

| التاريخ | المشروع | الحدث |
|---------|---------|--------|
| 2026-11-04 | الكل | إنشاء `*-context.md` و`*-progress.md` لكل مشروع + `system-*`؛ نسخ مراجع `docs/*.md` |
| (سابق) | `security_backEnd` | إكمال **T-01** (مخطط DB + هيكل الحل) |
| 2026-11-04 | `security_backEnd` | إقرار إغلاق T-02 توثيقياً وفق تقرير Cursor بنتائج 60/60 اختباراً وبناء نظيف؛ T-03 التالية ولم يبدأ تنفيذها. |
| 2026-11-05 | `security_backEnd` | إغلاق بطاقة **BE-02/SS-P2-010** (تسجيل جهاز ذرّي)؛ T-03 تبقى جزئية؛ التالية SS-P2-020. |
| 2026-11-06 | `security_backEnd` | إغلاق بطاقة **BE-02/SS-P2-020** (ربط PENDING / إقرار الملكية)؛ T-03 تبقى جزئية (2/3)؛ التالية SS-P2-030. |
| 2026-11-06 | `security_backEnd` | إغلاق **BE-02/SS-P2-030** وإغلاق **T-03** كاملة؛ التالية T-04 (لم تُبدأ). |
| 2026-11-06 | `security_backEnd` | إغلاق **T-04 / BE-T-04** (وارد حالة + API مؤشرات)؛ Mosquitto الحي وG1 **غير منجزين**؛ التالية T-05 (لم تُبدأ). |
| 2026-11-06 | `security_backEnd` | إغلاق **T-09 / BE-T-09** (FCM Fake + push_tokens)؛ Firebase الحي معطّل؛ T-06…T-08 بلا إغلاق رسمي؛ لا بدء تلقائي لـ T-10. |
| 2026-11-17 | Flutter | إغلاق **MOB-T-01** و**WEB-T-01**. تشغيل Android/iOS مؤجّل بموافقة المالك وليس نجاحاً. التالية الموبايل T-02 بانتظار التنفيذ؛ WEB-T-02 لم تبدأ. |
| 2026-11-17 | `security_mobile` | إغلاق **MOB-T-02** بعد `APPROVE TASK CLOSURE` (جلسة/HTTP/single-flight؛ test 14/14؛ APK dev). |
| 2026-11-17 | حوكمة | استثناء Autonomous Sequential Mobile في `AGENTS.md` و`task-execution.mdc` (إغلاق/سلسلة تلقائية لـ MOB فقط). |
| 2026-11-17 | `security_mobile` | إغلاق تلقائي **MOB-T-03** (قائمة أجهزة؛ test 20/20؛ APK). بدء **T-04**. |
| 2026-11-17 | `security_mobile` | **MOB-T-04** عميل أوامر جاهز (test 22/22؛ APK)؛ التسلسل توقف — بطاقات ACK تحتاج G1. |
| 2026-11-17 | حوكمة | تعديل AGENTS/6A: تعليق `APPROVE TASK CLOSURE` للموبايل؛ G1 المؤجّل لا يوقف السلسلة. |
| 2026-11-17 | `security_mobile` | إغلاق تلقائي **T-04…T-08** (نطاق عميل). test ختامي **34/34**. تقرير: `docs/reports/mobile/MOBILE-FINAL-REPORT.md`. |
| 2026-11-17 | `admin_web` | إغلاق تلقائي **WEB-T-04** (تفاصيل وأوامر؛ test 38/38؛ `flutter build web --release`). G1/ACK وOWNERSHIP_SYNC الحي **BLOCKED**. التالية **WEB-T-05**. |
| 2026-11-17 | `admin_web` | إغلاق تلقائي **WEB-T-05** (سجل حوادث/أوامر؛ test 58/58؛ `flutter build web --release`). نقل ملكية حي **NOT VERIFIED**. التالية **WEB-T-06**. |
| 2026-11-18 | `admin_web` | إغلاق تلقائي **WEB-T-07** (سجل إدارة وتنبيه إداري؛ test 76/76؛ `flutter build web --release`). تسليم FCM الحي **NOT VERIFIED / BLOCKED**. زُامن عدّ T-06 الذي كان مغلقاً في قائمة المهام. التالية **WEB-T-08**. |
| 2026-11-18 | `admin_web` | إغلاق تلقائي **WEB-T-08** (مجموعة قبول العميل؛ test 80/80؛ `flutter analyze` نظيف؛ `flutter build web --release`). CSRF/Origin الحي وG1/ACK ونقل الملكية الحي وFCM الحي والمتصفح ضد Backend حقيقي **BLOCKED / NOT VERIFIED**. لا مهمة ويب تالية داخل التسلسل. التقرير: `docs/reports/web/WEB-FINAL-REPORT.md`. |
| 2026-11-18 | `admin_web` | إغلاق استكمال **WEB-C-01…C-06** خارج 21/50 (إعادة تحقق C-06: test 121/121). الحكم SOFTWARE COMPLETE — EXTERNAL DEPENDENCIES PENDING. `WEB-EXT-09` مكتمل محليًا. `WEB-EXT-08` PARTIAL. ليست جاهزية إنتاج. التقرير: `docs/reports/web/completion/WEB-SOFTWARE-COMPLETION-FINAL-REPORT.md`. |
| 2026-11-19 | `security_esp` | إغلاق فجوات **ESP-C-03…C-06** (إعادة فتح ثم إغلاق ذاتي): طبقة `connectivity` + ربط `app_main`؛ host **100/100**؛ `idf.py fullclean/build` **1018/1018**؛ bin `0xea740`. لا flash ولا اختبار شبكة حي. العدّاد الرسمي 0/9 بلا تغيير. التقرير: `docs/reports/esp/ESP-SOFTWARE-COMPLETION-FINAL-REPORT.md`. |
| 2026-11-21 | حوكمة G0/G1 | تثبيت قرارات المالك. **لا** إغلاق بوابات/مهام؛ **21/50** بلا تغيير. التقرير: `G0-G1-OWNER-DECISIONS-REPORT.md`. |
| 2026-11-21 | `integration` | تنفيذ **INT-T-01** توثيقياً. تقرير: `INT-T-01-report.md`. |
| 2026-11-22 | `integration` | مراجعة تقنية مشتركة INT-T-01 (AI). المحضر: `INT-T-01-CROSS-PROJECT-REVIEW.md`. |
| 2026-11-22 | `integration` | **إغلاق INT-T-01** بموافقة المالك — مسودة MQTT v1 مقبولة؛ G1 تبقى BLOCKED. العدّاد **22/50** · Integration **1/6**. التقرير: `docs/reports/integration/INT-T-01-CLOSURE-REPORT.md`. |
| 2026-11-22 | `ops` | تنفيذ **OPS-T-01** (Compose+Postgres+Mosquitto ACL/TLS محلي؛ ACL 9/9). التقرير: `docs/reports/ops/OPS-T-01-report.md`. |
| 2026-11-22 | `ops` | **إغلاق OPS-T-01** بموافقة صريحة بعد تحقق التقرير. العدّاد **23/50** · Ops **1/6**. الإغلاق: `docs/reports/ops/OPS-T-01-CLOSURE-REPORT.md`. |
| 2026-11-22 | `integration` | تنفيذ **INT-T-02** (D-09 + ordering samples؛ schema 45؛ وارد 10). التقرير: `docs/reports/integration/INT-T-02-report.md`. |
| 2026-11-22 | `integration` | **إغلاق INT-T-02** بموافقة المالك — D-09 DOCUMENTATION ACCEPTED؛ G1 تبقى BLOCKED. العدّاد **24/50** · Integration **2/6**. الإغلاق: `docs/reports/integration/INT-T-02-CLOSURE-REPORT.md`. |
| 2026-11-22 | `integration` | تنفيذ **INT-T-03** (HTTP/OpenAPI draft). التقرير: `docs/reports/integration/INT-T-03-report.md`. |
| 2026-11-22 | `integration` | **إغلاق INT-T-03** بموافقة المالك — HTTP V1 DRAFT ACCEPTED؛ G1 تبقى BLOCKED. العدّاد **25/50** · Integration **3/6**. الإغلاق: `docs/reports/integration/INT-T-03-CLOSURE-REPORT.md`. |
| 2026-11-22 | `ops` | تنفيذ **OPS-T-02** (عزل بيئات/أسرار + سكربتات نظافة؛ ACL 9/9 انحدار). التقرير: `docs/reports/ops/OPS-T-02-report.md`. |
| 2026-11-22 | `ops` | **إغلاق OPS-T-02** بموافقة المالك — ENVIRONMENT ISOLATION ACCEPTED؛ G1 تبقى BLOCKED. العدّاد **26/50** · Ops **2/6**. الإغلاق: `docs/reports/ops/OPS-T-02-CLOSURE-REPORT.md`. |

| 2026-11-22 | `ops` | تنفيذ **OPS-T-03** (قوالب staging + live/ready + Test-OpsT03؛ HTTPS حي NOT VERIFIED). بانتظار موافقة الإغلاق. العدّاد **26/50** · Ops **2/6** بلا تغيير. التقرير: `docs/reports/ops/OPS-T-03-report.md`. |
| 2026-11-22 | `ops` | تحقق تكميلي OPS-T-03: Forwarded Headers مقيّدة، صورة API محلية، صحة/إعادة تشغيل/volume، HTTPS مختبر فقط. H1–H7 العام ما زال معلّقاً. العدّاد **26/50** · Ops **2/6**. التقرير: `docs/reports/ops/OPS-T-03-supplement-report.md`.
| 2026-11-22 | `ops`/`integration` | استكمال برمجي تحت تفويض Autonomous Sequential: OPS-T-04 (نسخ/استعادة، 7/7 PASS محلياً)، OPS-T-05 جزئي (6/6 PASS، لوحة/تنبيه دائم فجوة متبقية)، OPS-T-06 BLOCKED BY HARDWARE/FIELD، INT-T-04 مصفوفة جاهزية G1 + سجل تغييرات (G1-10 بشري لم يُجرَ)، INT-T-05 فجوة NFR-008 عولجت، INT-T-06 تحقق استيفاء كامل. **لا إغلاق رسمي، لا تغيير على 26/50 أو Ops 2/6 أو Integration 3/6 أو أي بوابة.** التقرير الموحد: `docs/reports/software-completion/OPS-INT-FINAL-SOFTWARE-COMPLETION-REPORT.md`.
| 2026-11-22 | `ops`/`integration` | **جولة إغلاق فجوات نهائية**: OPS-T-04 تدقيق أمني (HMAC تلاعب + تنبيه حقيقي + جدولة قابلة للنشر؛ 10/10 PASS مرتين)، OPS-T-05 أُغلقت فجوته البرمجية الوحيدة (مراقبة دورية + لوحة + تنبيه حقيقي مُختبَر فشل/تعافي؛ 13/13 PASS مرتين)، مراجعة INT-T-04 (تثبيت G1-10 BLOCKED بلا تغيير)، INT-T-05 (فصل صريح قبول الإعداد عن قبول تنفيذ G2)، INT-T-06 (توصية إغلاق موثّقة لمراجعة المالك). **لا إغلاق رسمي، لا تغيير على 26/50 أو Ops 2/6 أو Integration 3/6 أو أي بوابة.** التقرير التكميلي: `docs/reports/software-completion/OPS-INT-FINAL-GAP-CLOSURE-REPORT.md`. |
| 2026-11-22 | `integration` | **إغلاق INT-T-06** بموافقة مالك صريحة — `DEFINITION OF DONE ACCEPTED`؛ G1 تبقى BLOCKED. العدّاد **27/50 (54%)** · Integration **4/6**. الإغلاق: `docs/reports/integration/INT-T-06-CLOSURE-REPORT.md`. |
| 2026-11-22 | `integration` | **تدقيق قبول INT-T-05** بطلب مالك: نص البطاقة يشترط نجاح السيناريوهات فعلياً ضمن معيار قبولها ويعتمد على جاهزية staging/عتاد — بخلاف T-01/T-02/T-03 التي كتبت قبولها على نطاق مسودة فقط. **لا تُغلق مستقلة عن G2 دون قرار مالك رسمي بتعديل النطاق في مرجع المتطلبات.** لم تُغلق. العدّاد بلا تغيير. التقرير: `docs/reports/integration/INT-T-05-ACCEPTANCE-AUDIT.md`. |
| 2026-11-22 | `security_backEnd` | مراجعة مستقلة لتقرير استكمال Backend (Cursor، T-05…T-13): بناء وانحدار مُعاد تشغيله مستقلاً ومطابق تماماً (134/134 وحدة؛ 189 Passed/2 Failed تكامل — الفشلان بيئة وسيط لا عطل حقيقي)؛ لا أسرار/لا `[x]`/لا تفعيل إنتاجي/لا commit من الجولة. **تدقيق قبول + إغلاق BE-T-08** (أدلة اختبار فعلية، لا علاقة بـG1) **وBE-T-11** (أُثبت تشغيل API فعلياً على `ops/staging` المحلي بعد بناء ناقص من Cursor) بموافقة مالك صريحة. T-05/T-06/T-07 تبقى بانتظار G1 صراحةً في نص بطاقاتها؛ T-12 يحتاج اختبار staging + قرار سياسة D-06؛ T-13 سقالة فقط بانتظار D-03؛ T-10 PARTIAL حقيقي. العدّاد **29/50 (58%)** · Backend **7/13**. تقارير الإغلاق: `docs/reports/backend/BE-T-08-CLOSURE-REPORT.md` · `BE-T-11-CLOSURE-REPORT.md`. |
| 2026-11-30 | `ops` | **إغلاق OPS-T-03** بموافقة مالك صريحة `APPROVE TASK CLOSURE: OPS-T-03` — نشر معزول/probes/رجوع (OPS-02/04/05) مُختبَرة محلياً؛ اختبار HTTPS حي يبقى **مؤجَّلاً خارجياً** على `DEP-OPS-03` (لا مضيف staging عام) بقرار مالك مسجَّل صراحة، وليس فشلاً أو عطلاً. **ليست** اعتماد G1 ولا تفعيل MQTT إنتاجي ولا نشر VPS فعلي. العدّاد **30/50 (60%)** · Ops **3/6**. الإغلاق: `docs/reports/ops/OPS-T-03-CLOSURE-REPORT.md`. |
| 2026-12-01 | `ops` | **إغلاق OPS-T-04 و OPS-T-05** بتفويض مالك «أغلق كل ما يلزم إغلاقه». T-04: نسخ/استعادة محلية + `DEP-OPS-04` معلّق. T-05: مراقبة/correlation. العدّاد **32/50 (64%)** · Ops **5/6**. الإغلاق: `OPS-T-04-CLOSURE-REPORT.md` · `OPS-T-05-CLOSURE-REPORT.md`. |
| 2026-12-01 | `fcm` (خارج 50) | **إغلاق FCM-C-03…C-07** — عدّاد مرحلة FCM **7/7**. مؤجّلات: iOS، R-07B، staging/prod تشغيلي، سلسلة عتاد/G1. الإغلاق: `docs/reports/fcm/FCM-C-03-to-C-07-CLOSURE-REPORT.md`. |
| 2026-12-02 | `integration` | `APPROVE TASK CLOSURE: INT-T-04` مستلمة → إعادة تحقق **رفض الإغلاق**: معيار القبول «محضر اعتماد G1» / `G1-10` غير مستوفًى. بُطّاقتا الاختبارات+changelog فقط `[x]`. **العدّاد بلا تغيير 32/50 · Integration 4/6.** G1 تبقى BLOCKED. التقرير: `docs/reports/integration/INT-T-04-CLOSURE-REVALIDATION.md`. |
| 2026-12-02 | `security_backEnd` | **إغلاق BE-T-12** بموافقة `APPROVE TASK CLOSURE: BE-T-12` — مدة احتفاظ 30 يوماً معتمدة؛ purge آمن؛ اختبارات retention + archive history Passed على Postgres ops؛ العامل `Enabled=false` حتى تفويض بيئة. العدّاد **33/50 (66%)** · Backend **8/13**. الإغلاق: `docs/reports/backend/BE-T-12-CLOSURE-REPORT.md`. |

## التالي على مستوى النظام

1. **INT-T-04**: محضر اعتماد G1 بشري (ESP+Backend+Flutter) أو تعديل رسمي لنطاق قبول البطاقة ثم موافقة إغلاق جديدة — التحضير البرمجي جاهز.
2. **Ops 5/6**: المتبقي **OPS-T-06** ميداني فقط (BLOCKED BY HARDWARE/FIELD).
3. G0=`NOT CLOSED` · G1=`BLOCKED` · لا أوامر/حوادث إنتاج قبل اعتماد G1.
4. `INT-T-05`: الربط الكامل ببوابة G2 باقٍ — غير قابلة للإغلاق المستقل.
5. مرحلة FCM **7/7 مغلقة**؛ المتبقي الخارجي (iOS / هاتف ثانٍ / G1+عتاد) — **ليست جاهزية إنتاج**.

## قواعد المزامنة

1. حدّث `*-progress.md` الخاص بالمشروع أولاً (سجل + مؤشرات).
2. انقل صف اللوحة هنا إن تغيّر العدّ أو المهمة الجارية.
3. حدّث `*-context.md` إن تغيّر المانع أو الهوية أو التبعية — لا تكرر السجل الزمني هناك.
4. علّم `[x]` في `*-development-tasks.md` فقط بعد القبول وتعريف الإنجاز.

**حدود الدليل:** عدّ المهام المكتملة على مستوى T-xx = **8/13 للباك بعد BE-T-12**، و8/8 للموبايل، و8/8 للويب، و**4/6 للتكامل بعد INT-T-01+INT-T-02+INT-T-03+INT-T-06**، و**5/6 للتشغيل بعد OPS-T-01…T-05** (المجموع **33/50، 66%**). مرحلة FCM المستقلة **7/7** ولا تدخل في 50. `DEP-OPS-03`/`DEP-OPS-04` يبقيان خارجيين معلّقين. `INT-T-05` و`OPS-T-06` مرتبطان بميدان/G2. مسودات MQTT لا تغلق G1 ولا تفعّل MQTT الإنتاجي. قوالب staging/prod ≠ نشر فعلي. مخططات استجابة OpenAPI ليست مكتملة لجميع DTOs. في الباك: T-05/T-06/T-07 بلا `[x]` بانتظار G1؛ T-08/T-11/T-12 مغلقتان (عامل الاحتفاظ معطّل افتراضياً). إغلاق بطاقات الويب/الموبايل/FCM ليس جاهزية إنتاج.
