# BE-T-10 — تقرير تدقيق/تحديث مصفوفة القبول (2026-12-02)

| الحقل | القيمة |
|--------|--------|
| المهمة | `BE-T-10` / `T-10` — التكامل الآلي وبوابة القبول الخلفية |
| التفويض | المالك: «ابدا» بعد جاهزية معلنة لنطاق تدقيق المصفوفة مقابل Postgres+Mosquitto المحلي |
| التاريخ | 2026-12-02 |
| الحكم | **CLOSED** بموافقة `APPROVE TASK CLOSURE: BE-T-10` — انظر [`BE-T-10-CLOSURE-REPORT.md`](./BE-T-10-CLOSURE-REPORT.md) |
| G1 | **غير مغلقة** · بلا تغيير حكم · بلا تفعيل MQTT إنتاجي |

---

## 1. النطاق والاعتماديات

- البطاقات: `SS-P9-010` · `SS-P9-020` · `SS-P9-030`
- الاعتماديات: تنفيذ اختباري لـ T-05/T-06/T-07 موجود؛ T-09/T-11/T-12 مغلقة سابقاً؛ إغلاقها الإنتاجي حيث ينطبق يبقى مرتبطاً بـ G1
- **خارج النطاق صراحة:** اعتماد `G1` · Firebase الحي · commit/push · تعليم `[x]` قبل موافقة الإغلاق · بدء `BE-T-13`

## 2. البيئة الفعلية

| مورد | دليل |
|------|------|
| PostgreSQL | حاوية `smartsecurity-postgres` healthy · `127.0.0.1:5433` · `ESP32_SECURITY_TEST_DB` |
| Mosquitto | حاوية `smartsecurity-mosquitto` healthy · `127.0.0.1:1883` · مستخدم `srv` (كلمة المرور من `ops/.env` — غير مذكورة هنا) |
| بناء | `dotnet build Backend.sln` → **0 Error / 0 Warning** |

## 3. أوامر الاختبار والنتائج

```text
dotnet build Backend.sln
# Build succeeded. 0 Warning(s). 0 Error(s).

dotnet test Application.Tests/Application.Tests.csproj --no-build
# Passed! - Failed: 0, Passed: 136, Skipped: 0, Total: 136, Duration: 6 s

dotnet test API.IntegrationTests/API.IntegrationTests.csproj --no-build --filter "FullyQualifiedName~LiveMqtt"
# Passed! - Failed: 0, Passed: 17, Skipped: 0, Total: 17, Duration: 3 m

dotnet test API.IntegrationTests/API.IntegrationTests.csproj --no-build
# Passed! - Failed: 0, Passed: 192, Skipped: 0, Total: 192, Duration: 19 m 40 s
```

مقارنة بجلسة 2026-11-22 السابقة (`189 Passed / 2 Failed` على `LiveMqttBrokerIntegrationTests`): **مسار Mosquitto الحي المحلي أصبح أخضر بالكامل في هذه الجولة.**

## 4. مصفوفة البطاقات → الأدلة

| بطاقة | التصنيف | الدليل |
|-------|---------|--------|
| SS-P9-010 | `VERIFIED` | وحدات قواعد العمل **136/136** |
| SS-P9-020 | `VERIFIED` (محلي) | تكامل PostgreSQL+MQTT **192/192**؛ Live MQTT **17/17**؛ إعدادات الإنتاج تبقى معطّلة |
| SS-P9-030 | `VERIFIED` (تحديث) | `security_backEnd/docs/BE_T10_ACCEPTANCE_TRACEABILITY_MATRIX.md` مؤرّخ 2026-12-02 |

### عيّنة AC-T (خادم فقط)

| AC-T | التصنيف | ملاحظة موجزة |
|------|---------|--------------|
| AC-T-17 / 20 / 21 / 24 / 25 | `VERIFIED` | Postgres (+ Fake FCM لـ 24) |
| AC-T-03…08 / 10–12 / 14 / 16 / 18 / 19 / 23 | `PARTIAL` | خادم مثبت؛ ينقص UI/ESP/Firebase/G1 إنتاجي حسب الصف |
| AC-T-09 | `BLOCKED` | `D-03` |
| AC-T-01 / 02 / 13 / 15 / 22 | `NOT VERIFIED` | خارج نطاق BE أو ops ميداني |

التفاصيل الكاملة في المصفوفة المحدَّثة.

## 5. الملفات المعدَّلة

| ملف | التغيير |
|-----|---------|
| `security_backEnd/docs/BE_T10_ACCEPTANCE_TRACEABILITY_MATRIX.md` | إعادة تدقيق كاملة بأدلة 2026-12-02 |
| `security_backEnd/backend-current.md` | ورقة مهمة BE-T-10 جارية |
| `docs/reports/backend/BE-T-10-report.md` | هذا التقرير (يستبدل ملخص 2026-11-22) |

**لم يُمس:** `backend-development-tasks.md` (`[x]`) · `backend-progress.md` العدّادات · `system-progress.md` · عقود `integration` · حكم G1.

## 6. المخاطر والقرارات المتبقية

1. نجاح Mosquitto المحلي **لا** يفعّل `Mqtt:Inbound` / `LivePublishEnabled` / `Outbox` في البيئات الملتزمة.
2. `OWNERSHIP_SYNC` الحي على عتاد وإقرار الملكية من الجهاز يبقيان جزئيين حتى اعتماد G1/ESP.
3. AC-T على staging/ميداني تبقى `☐` في `integration-acceptance-matrix.md`.
4. إغلاق BE-T-10 لا يغلق T-05/T-06/T-07 ولا G2.

## 7. الحكم

**CLOSED** — استُوفي قبول BE-T-10 على نطاق الخادم المحلي (وحدات + PostgreSQL + Mosquitto) مع تحديث SS-P9-030، **دون** اعتماد G1. موافقة المالك: `APPROVE TASK CLOSURE: BE-T-10` (2026-12-02).

## 8. مقتطف هندسي

اختبارات Mosquitto الحي يجب أن تفشل أو تُتخطى صراحة عند غياب الوسيط (`SkipUnless` / بوابة TCP)، لا أن تمرّ عبر ناشر وهمي يُحسب دليلاً. في هذه الجولة، بعد تشغيل `ops` Compose مع اعتمادات `srv`، نجحت `Outbox_Dispatch_Delivers_ExecuteCommand_To_Real_Broker_Subscriber` و`LiveMqttInbound*` و`LiveMqttTlsReliabilityTests` معاً (**17/17**) بينما بقيت إعدادات التطبيق الملتزمة تعطّل المسار الإنتاجي — فصلٌ واضح بين «إثبات محلي» و«تفعيل إنتاج».

**تحقق:** `MqttBrokerTestGate` + فلتر `FullyQualifiedName~LiveMqtt` على مكدس `127.0.0.1:1883`.
