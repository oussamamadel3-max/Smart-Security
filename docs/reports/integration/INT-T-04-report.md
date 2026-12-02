# INT-T-04 — تقرير تنفيذ بوابة اعتماد G1

| الحقل | القيمة |
|--------|--------|
| المهمة | `INT-T-04` / `T-04` |
| التاريخ | 2026-11-22 (أصل التحضير) · تحديث انحدار **2026-12-02** |
| الحكم | **SOFTWARE/DOCUMENTATION PREPARATION COMPLETE — TRIPARTITE REVIEW (G1-10) NOT CONDUCTED — G1 REMAINS BLOCKED** |
| إغلاق رسمي | **لا** — بعد `APPROVE TASK CLOSURE: INT-T-04` أُجريت إعادة تحقق ورفض الإغلاق (`INT-T-04-CLOSURE-REVALIDATION.md`) |
| العدّاد | لا تغيير — Integration **4/6** (INT-T-04 تبقى مفتوحة) |
| البوابات | G1 = **BLOCKED** (بلا تغيير) |

---

## 1. النطاق الرسمي

مراجعة مشتركة ESP + باك إند + Flutter؛ تثبيت الحقول التفصيلية لـACK/STATE وفق D-09، وقائمة حقول مجمَّدة؛ اختبار توافق لكل طرف (جهاز/عامل/عميل) ضد الأمثلة. القبول: محضر اعتماد G1؛ لا إغلاق مسارات إنتاج أوامر/حوادث قبل هذا الاعتماد.

## 2. ما كان موجوداً سابقاً

`docs/gates/G1-evidence.md` يسجّل أحكام G1-01…G1-11 بالتفصيل (10/11 `BLOCKED`، G1-11 `PASS` لكونه سجل أدلة فقط). `docs/gates/G1-contract-decisions.md` يسجّل القرارات الثمانية المعتمدة من المالك (2026-11-16، أُعيد تأكيدها 2026-11-21) دون اعتماد البوابة. لا مصفوفة واحدة تربط هذه الأحكام بمدخلات مراجعة ثلاثية، ولا سجل `schemaVersion` منفصل.

## 3. الأعمال المنفَّذة فعلياً

1. `integration/contracts/G1-READINESS-REVIEW-MATRIX.md` — مصفوفة واحدة تفهرس كل معيار G1-01…G1-11 إلى: الحالة، دليل التنفيذ، دليل الاختبار، الفجوة المحددة المتبقية، الجهة المطلوبة للتوقيع. تقرّ صراحة أن **G1-10 (مراجعة توافق ESP+Flutter) لا يمكن إجراؤها هنا** لعدم وجود ممثل ESP أو Flutter بشرياً ولا firmware فعلي.
2. `integration/contracts/CONTRACT-CHANGELOG.md` — سجل تغييرات العقد لكل `schemaVersion=1` (الإصدارات منذ INT-T-01/T-02/T-03 والقرارات الثمانية) + قائمة الحقول المجمَّدة مقابل المفتوحة.
3. إعادة تشغيل اختبارات توافق العقد المتاحة برمجياً (بلا عتاد) كدليل انحدار طازج لهذه الجلسة (القسم 5).

## 4. الملفات الجديدة/المعدّلة

**جديدة:** `integration/contracts/G1-READINESS-REVIEW-MATRIX.md` · `CONTRACT-CHANGELOG.md` · هذا التقرير.
**معدّلة:** لا تعديل على `G1-decision.md` أو `G1-evidence.md` أو `G1-contract-decisions.md` — هذه الملفات **مرجع لا يُعاد كتابته**، فقط يُفهرَس.

## 5. الاختبارات المنفَّذة ونتائجها الفعلية (هذه الجلسة)

```text
dotnet test Application.Tests/Application.Tests.csproj --filter FullyQualifiedName~MqttDraftV1SchemaTests
# Passed: 45, Failed: 0, Skipped: 0

dotnet test Application.Tests/Application.Tests.csproj --filter "FullyQualifiedName~HttpOpenApiDraftTests|FullyQualifiedName~OwnerDeviceCommandAcceptanceRulesTests|FullyQualifiedName~OwnerDeviceCommandRulesTests"
# Passed: 33, Failed: 0, Skipped: 0

(security_mobile) flutter test device_command_entity_test.dart command_poll_policy_test.dart
# All tests passed! (5)

(admin_web) flutter test device_detail_command_guards_test.dart
# All tests passed! (6)
```

كل هذه اختبارات وحدة/في الذاكرة ضد شكل العقد المسودة؛ لا تُشغَّل ضد وسيط حي أو عتاد في هذه الجولة (أُعيد تشغيلها آخر مرة في `G1-evidence.md` بتواريخها الأصلية؛ لم يُعَد تكرارها هنا لتفادي استهلاك وقت الجلسة على نتائج لم تتغير).

## 6. الأعمال المعلّقة

- **G1-10 (المراجعة الثلاثية)** — تحتاج ممثلاً بشرياً من ESP ومن Flutter، ولا تُستبدَل بمراجعة AI وفق نص البطاقة ("مراجعة مشتركة ESP + باك إند + Flutter"؛ هذا أبعد من توثيق مسودة كما حدث في INT-T-01/02/03).
- **G1-02/03/05/06/07/08/09** — تبقى `BLOCKED` لنفس الأسباب المسجَّلة في `G1-evidence.md` (عتاد، شهادة بيئة معتمدة، إلخ) ولا علاقة لها بعمل هذه الجلسة.

## 7. الاعتماديات

`G1-READY-FOR-APPROVAL` تتطلب الخطوات الست في `docs/gates/G1-decision.md` → "أصغر خطوات قبل READY FOR APPROVAL"، وأهمها هنا: محضر مراجعة ESP+Backend+Flutter (بند 6) الذي يبقى بشرياً بامتياز.

## 8. حالة القبول الرسمية

**NOT READY TO CLOSE — FORMAL/HUMAN REVIEW DEPENDENCY.** الجزء البرمجي (سجل تغييرات + مصفوفة فهرسة + إعادة تشغيل اختبارات) منفَّذ؛ المراجعة الثلاثية نفسها لا يمكن إجراؤها آلياً، وهذا — لا نقص في العمل البرمجي — سبب عدم الإغلاق.

## 9.1 إضافة جولة إغلاق الفجوات 2026-11-22 — تثبيت بلا إعادة فتح

لا تعديل جديد على `G1-READINESS-REVIEW-MATRIX.md` أو `CONTRACT-CHANGELOG.md` في هذه الجولة (لا سبب لإعادة تنفيذ عمل مكتمل). تحقّق هذه الجولة اقتصر على تثبيت ما يلي دون تغييره:

- **`G1-10` يبقى `BLOCKED` حرفياً** — لا مراجعة ثلاثية بشرية (ESP+Backend+Flutter) أُجريت أو زُعم إجراؤها.
- **كل الاختبارات الميدانية/العتادية تبقى `NOT VERIFIED`** — لم يُشغَّل أي اختبار على عتاد `security_esp` فعلي أو موقع ميداني.
- لم تُعتمد أي من القرارات الثمانية لـ`G1` من جديد ولم تُعاد فتحها.
- `G1` نفسها تبقى `BLOCKED` بلا أي تغيير على حكمها في `docs/gates/G1-decision.md`.

## 9.2 إعادة تشغيل انحدار توافق العقد — 2026-12-02 (START TASK)

بأمر المالك `start` ثم `اكمل` — إعادة تشغيل اختبارات التوافق البرمجية فقط. **لا محضر ثلاثي. لا اعتماد G1. لا إغلاق INT-T-04.**

```text
# Backend — security_backEnd
dotnet test Application.Tests/Application.Tests.csproj --filter "FullyQualifiedName~MqttDraftV1SchemaTests|FullyQualifiedName~HttpOpenApiDraftTests|FullyQualifiedName~OwnerDeviceCommandAcceptanceRulesTests|FullyQualifiedName~OwnerDeviceCommandRulesTests"
# Passed: 79, Failed: 0, Skipped: 0

# Mobile — security_mobile
flutter test test/features/devices/device_command_entity_test.dart test/features/devices/command_poll_policy_test.dart
# All tests passed! (5)

# Web — admin_web
flutter test test/features/devices/device_detail_command_guards_test.dart
# All tests passed! (6)
```

| مجموعة | النتيجة | الحكم |
|--------|---------|--------|
| Backend contract filters | 79 PASS | `VERIFIED` (وحدة/ذاكرة ضد مسودة العقد) |
| Mobile command guards | 5 PASS | `VERIFIED` (عميل فقط؛ ليس توافق جهاز) |
| Web command guards | 6 PASS | `VERIFIED` (عميل فقط؛ ليس توافق جهاز) |
| Live broker / ESP32 / G1-10 | لم يُشغَّل | `BLOCKED` / `NOT VERIFIED` |

**الحكم بعد هذه الجولة:** `NOT READY TO CLOSE` · `G1` = **BLOCKED** · `G1-10` = **BLOCKED** · العدّاد بلا تغيير (Integration 4/6 · النظام كما هو).

## 9. الدرس الهندسي المستفاد

**المفهوم:** بوابة اعتماد تعتمد صراحة على توقيع أطراف بشرية متعددة المشاريع (`G1-10`) لا يمكن "استكمالها برمجياً" بإعادة صياغة وثائق موجودة — إعادة الفهرسة تُسهّل المراجعة البشرية لاحقاً لكنها لا تحل محلها.
**لماذا يهم:** تفويضات "الاستكمال البرمجي المتسلسل" يجب أن تُفرِّق بوضوح بين "تحضير دليل" و"إغلاق بند يتطلب حكماً بشرياً"، وإلا خطر تضخيم شعور الاكتمال دون أساس.
**متى يُطبَّق:** أي بوابة/بطاقة تذكر "مراجعة مشتركة" أو "توقيع" كشرط قبول صريح.
**تحقق عملي:** `docs/gates/G1-evidence.md` → "معيار G1" → `G1-10` يبقى `BLOCKED` حرفياً بعد هذه الجلسة، وهذا التقرير لا يغيّره.
