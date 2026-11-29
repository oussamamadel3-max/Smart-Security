# مصفوفة استكمال Backend البرمجي (T-05…T-13)

التاريخ: 2026-11-22  
التفويض: MASTER PROMPT — BACKEND SOFTWARE COMPLETION (مالك-مفوَّض)  
العدّاد الرسمي: **بلا تغيير** (5/13 Backend · 27/50 نظام) · G0/G1/G2 **بلا تغيير**

## تصنيفات الأعمال

| التصنيف | المعنى |
|---------|--------|
| SOFTWARE | قابل للتنفيذ الآن بلا عتاد أو اعتماد G1 |
| LOCAL RUNTIME | PostgreSQL / Mosquitto محلي عبر `ops/docker-compose.yml` |
| BLOCKED BY G1 | إغلاق إنتاجي أو مسار MQTT/ACK حي |
| BLOCKED BY HARDWARE | ESP32 / قياسات D-01… |
| BLOCKED BY DEPENDENCY | D-03 / D-06 تشغيلي / إغلاق رسمي سابق |
| FORMAL APPROVAL | `APPROVE TASK CLOSURE: BE-T-XX` |

## T-05 — الأوامر وOutbox والتأكيد

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| انحدار أوامر PostgreSQL | LOCAL RUNTIME | إعادة تشغيل ضمن الحزمة 189/191 تكامل (فشلان MQTT حي فقط) |
| فجوة `MutedAt` (DEP-BE-MUTED) | SOFTWARE | **منفَّذ** — `TryRecordMuteAcknowledgementAsync` + اختبار `Mute_Command_Ack_Sets_MutedAt_...` |
| نشر MQTT حي / G1 | BLOCKED BY G1 | لم يُفعَّل `Mqtt:*:Enabled` في `appsettings.json` |
| إغلاق `[x]` | FORMAL APPROVAL | موصى: SOFTWARE COMPLETE — G1 PENDING |

## T-06 — الحوادث وEVENT_PERSISTED

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| `AlarmEventIngestTests` / انحدار | LOCAL RUNTIME | ضمن 189/191 |
| FCM/MQTT إنتاجي | BLOCKED BY G1 | Fake فقط |
| إغلاق | FORMAL APPROVAL + G1 | SOFTWARE COMPLETE — G1 PENDING |

## T-07 — نقل الملكية

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| `OwnershipTransferHttpTests` | LOCAL RUNTIME | انحدار ضمن الحزمة |
| OWNERSHIP_SYNC حي | BLOCKED BY G1 | No-Op Broker |
| إغلاق | FORMAL APPROVAL | SOFTWARE COMPLETE — G1 PENDING |

## T-08 — لوحة الأدمن

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| `AdminDashboardHttpTests` | LOCAL RUNTIME | انحدار |
| FCM حي | BLOCKED BY G1 | Fake |
| إغلاق | FORMAL APPROVAL | SOFTWARE COMPLETE — OWNER CLOSURE PENDING |

## T-09 — FCM (مغلقة رسمياً)

| البند | التصنيف | ملاحظة |
|-------|---------|--------|
| — | — | لا عمل جديد؛ Fake افتراضي |

## T-10 — التكامل الآلي

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| SS-P9-010 وحدات | SOFTWARE | `Application.Tests` **137+** (انظر التقرير النهائي) |
| SS-P9-020 PostgreSQL | LOCAL RUNTIME | 189/191؛ `LiveMqttBrokerIntegrationTests` **2 فشل** (بيئة Broker — لا يُعد تجاوز G1) |
| SS-P9-030 مصفوفة | SOFTWARE | موجودة؛ بدون تعديل جوهري |
| إغلاق | FORMAL APPROVAL | PARTIAL — EXTERNAL MQTT VALIDATION |

## T-11 — جاهزية الإطلاق (كود)

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| `/health/live` `/health/ready` | SOFTWARE | موجود مسبقاً |
| `/health/workers/*` | SOFTWARE | **منفَّذ** + `HealthProbeTests.Worker_Probes_...` |
| Correlation id (Ops مقترح) | SOFTWARE | **منفَّذ** `ObservabilityLogScopes` + اختبار أسرار |
| أسرار / مخزن إنتاج | BLOCKED BY DEPENDENCY | موثَّق؛ بلا قيم إنتاج |
| إغلاق | FORMAL APPROVAL | SOFTWARE COMPLETE — STAGING/SECRETS PENDING |

## T-12 — الاحتفاظ التشغيلي (D-06)

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| سياسة شهر SRS | BLOCKED BY DEPENDENCY | مبادئ D-06 معتمدة؛ تحقق تشغيلي معلّق |
| عامل purge | SOFTWARE | **منفَّذ** `OperationalRetentionService` (معطّل افتراضياً) |
| اختبار FK / ملكية | LOCAL RUNTIME | `OperationalRetentionTests` **Passed** |
| إغلاق | FORMAL APPROVAL | SOFTWARE COMPLETE — D-06 OPS VALIDATION PENDING |

## T-13 — NFR-008 / D-03

| البند | التصنيف | هذه الجلسة |
|-------|---------|------------|
| قيم إنتاج | BLOCKED BY DEPENDENCY | D-03 معلّق |
| بنية `NfrTiming` | SOFTWARE | **منفَّذ** + `NFR-008-DEVELOPMENT-TIMING.md` |
| اختبار مهلة 10ث | LOCAL RUNTIME | وحدات + مسار `TimedOut_*` موجود مسبقاً |
| إغلاق | FORMAL APPROVAL | SOFTWARE SCAFFOLD — D-03 PENDING |

## ترتيب التنفيذ المتبع

1. قراءة السياق والبطاقات.  
2. إنشاء هذه المصفوفة.  
3. DEP-BE-MUTED → BE-T-11 → BE-T-12 → BE-T-13 → انحدار اختبارات.  
4. تقارير البطاقات + التقرير الموحد (بدون `[x]` أو عدّاد).