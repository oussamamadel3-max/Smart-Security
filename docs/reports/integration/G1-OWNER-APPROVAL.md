# اعتماد بوابة G1 — موافقة مالك

| الحقل | القيمة |
|--------|--------|
| التاريخ | 2026-12-02 |
| المصدر | موافقة مالك صريحة: «اغتمد G1 ووثق» |
| الحكم | **`OWNER APPROVED — G1 GATE ADOPTED FOR V1`** |
| البوابة قبل | `G1 BLOCKED` |
| البوابة بعد | **`G1 APPROVED`** (اعتماد منتج/عقد v1) |
| MQTT إنتاجي | **يبقى `DISABLED`** حتى تفويض تشغيل منفصل (طبقة د في `G1-decision.md`) |
| العدّاد الرسمي عند الاعتماد | بلا تغيير تلقائي آنذاك (35/50) — لاحقاً أُغلق `INT-T-04` بموافقة منفصلة → **36/50** · Integration **5/6** |

---

## 1. ماذا يعتمد هذا المحضر

1. اعتماد **عقد الرسائل v1** المجمَّد في المسودات والمخططات:
   - `docs/contracts/mqtt/v1/*.schema.json`
   - `integration/contracts/MQTT-V1-DRAFT.md` (يُعامل بعد هذا المحضر كعقد معتمد لـ v1)
   - قرارات العقد الثمانية في `docs/gates/G1-contract-decisions.md`
   - تمثيل `D-09` / `COMMAND_ACK` + `resultStateSequence` وترتيب ACK/STATE كما في `contracts/D-09-COMMAND-ACK-AND-STATE.md`
2. اعتماد أن أدلة Backend المحلية (Postgres + Mosquitto/TLS اختباري + وحدات schema) **كافية لاعتماد بوابة G1 للمنتج v1** وفق قرار المالك.
3. رفع الحجب الوثائقي الذي كان يمنع اعتبار العقد «معتمداً» لإغلاق مهام الأوامر/الحوادث/الملكية **عند صدور** `APPROVE TASK CLOSURE: BE-T-05|06|07` لاحقاً.
4. استيفاء معيار «محضر اعتماد G1» المطلوب في بطاقة `INT-T-04` — **هذا الملف هو المحضر**.

## 2. ما يتنازل عنه المالك صراحةً (متبقّيات مؤجّلة لـ G2/ميدان)

المالك يعتمد G1 **رغم** أن المعايير التالية في `G1-READINESS-REVIEW-MATRIX.md` كانت `BLOCKED` بأدلة عتاد/بيئة إنتاج. تُسجَّل كـ **مخاطر متبقية مقبولة لـ v1 gate** وليست ادّعاء قياس عتاد:

| معيار | المتبقي المقبول |
|-------|-----------------|
| G1-02 | قياس عتاد NVS/`D-05` ميداني — مؤجّل؛ قيم D-03 v1 معتمدة منتجاً مسبقاً |
| G1-03 | شهادة TLS بيئة إنتاج معتمدة — مؤجّل؛ الإنتاج يبقى `UseTls=false` |
| G1-05…G1-09 | إثبات على ESP32 حقيقي / حذف محلي قبل EVENT_PERSISTED على عتاد — مؤجّل لـ G2/ميدان |
| G1-10 | مراجعة توافق ثلاثية بشرية مع firmware وعميل على العقد المجمَّد كجلسة منفصلة — **يستبدلها هذا المحضر كمالك منتج** لإغلاق بوابة العقد؛ التحقق الميداني يبقى لـ G2 |

## 3. ما لا يشمله الاعتماد

- **لا** تفعيل `Mqtt:Inbound:Enabled` / `LivePublishEnabled` / `Outbox:Enabled` / `UseTls=true` في appsettings الملتزم.
- **لا** إغلاق تلقائي لـ `INT-T-04` أو `BE-T-05` / `BE-T-06` / `BE-T-07` أو أي مهمة أخرى (يلزم `APPROVE TASK CLOSURE: …` لكل مهمة).
- **لا** إغلاق `G0` أو `G2`.
- **لا** ادّعاء أن اختبارات العتاد أو Firebase الحي أو staging العام نُفِّذت في هذه الجولة.
- **لا** تغيير عدّاد 35/50 تلقائياً.

## 4. أثر على المشاريع

| مشروع | الأثر |
|-------|--------|
| `integration` | G1 معتمدة؛ `INT-T-04` يصبح قابلاً للإغلاق عند `APPROVE TASK CLOSURE: INT-T-04` |
| `security_backEnd` | شرط «اعتماد G1» في بطاقات T-05/T-06/T-07 **مستوفًى**؛ الإغلاق الرسمي لكل بطاقة ما زال يحتاج موافقة مهمة |
| `security_esp` / Flutter | العقد v1 معتمد للاستهلاك؛ التحقق الميداني يبقى مطلوباً لـ G2 |
| `ops` | لا تفعيل MQTT إنتاجي بلا تفويض طبقة (د) منفصل |

## 5. المراجع المحدَّثة مع هذا المحضر

- `docs/gates/G1-decision.md`
- `docs/gates/G0-G1-remaining-dependencies.md` (`DEP-G1-01`)
- `integration/contracts/G1-READINESS-REVIEW-MATRIX.md`
- `integration/integration-context.md` · `integration-current.md` · `integration-development-tasks.md` (حالة INT-T-04)
- `system-context.md` · `system-progress.md` (سجل معلَم؛ بلا قفزة عدّاد)
- `AGENTS.md` (حدود ما بعد الاعتماد)
- `security_backEnd/backend-current.md` / `backend-context.md`
