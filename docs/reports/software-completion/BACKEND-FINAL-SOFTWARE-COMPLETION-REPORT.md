# التقرير الموحد — استكمال Backend البرمجي (T-05…T-13)

التاريخ: 2026-11-22  
التفويض: MASTER PROMPT — BACKEND SOFTWARE COMPLETION  
الحكم: **A — `BACKEND SOFTWARE COMPLETE — G1 / HARDWARE / FORMAL VALIDATION PENDING`**

## 1. الملخص التنفيذي

| البطاقة | البرمجي | التوصية |
|---------|---------|---------|
| T-05 | إغلاق فجوة `MutedAt` عند `MUTE_ALARM` + ACK | SOFTWARE COMPLETE — G1 PENDING |
| T-06 | بلا تغيير عقد؛ انحدار | SOFTWARE COMPLETE — G1 PENDING |
| T-07 | بلا تغيير؛ انحدار | SOFTWARE COMPLETE — G1 PENDING |
| T-08 | بلا تغيير؛ انحدار | SOFTWARE COMPLETE — OWNER PENDING |
| T-09 | مغلقة رسمياً مسبقاً | — |
| T-10 | انحدار واسع؛ MQTT حي جزئي | PARTIAL — EXTERNAL MQTT |
| T-11 | health/workers + correlation | SOFTWARE COMPLETE — STAGING PENDING |
| T-12 | عامل احتفاظ (معطّل افتراضياً) | SOFTWARE COMPLETE — D-06 OPS PENDING |
| T-13 | بنية `NfrTiming` + وثائق قياس تطويري | SCAFFOLD — D-03 PENDING |

## 2. مصفوفة المهام

| البطاقة | رسمي `[x]` | برمجي | اختبارات | يحتاج مالك؟ | أدلة خارجية |
|---------|------------|-------|----------|-------------|-------------|
| T-05 | لا | مكتمل ضمن النطاق | انحدار + mute ACK | نعم إغلاق | G1 |
| T-06 | لا | مسبقاً | انحدار | نعم | G1 |
| T-07 | لا | مسبقاً | انحدار | نعم | G1 |
| T-08 | لا | مسبقاً | انحدار | نعم | FCM حي اختياري |
| T-10 | لا | جزئي | 189/191 | نعم | Mosquitto حي G1 |
| T-11 | لا | مكتمل ضمن النطاق | worker probe + وحدات | نعم إغلاق | staging/أسرار |
| T-12 | لا | مكتمل ضمن النطاق | retention test | نعم | D-06 تشغيلي |
| T-13 | لا | scaffold فقط | وحدات binding | نعم | D-03 |

## 3. ملفات معدَّلة / جديدة (ملخّص)

| منطقة | ملفات |
|--------|--------|
| MutedAt / ACK | `DeviceInboundTelemetryService.cs`, `IAlarmEventRepository.cs`, `AlarmEventRepository.cs` |
| Correlation | `ObservabilityLogScopes.cs`, logging في `OwnerDeviceCommandService`, `OutboxDispatchService` |
| T-11 health | `WorkerConfigurationHealthChecks.cs`, `Program.cs` |
| T-12 | `OperationalRetentionOptions`, `OperationalRetentionService`, `OperationalRetentionHostedService`, `OPERATIONAL-RETENTION-D06.md` |
| T-13 | `NfrTimingOptions`, `NFR-008-DEVELOPMENT-TIMING.md` |
| اختبارات | `DeviceCommandLifecycleTests`, `OperationalRetentionTests`, `HealthProbeTests`, `ObservabilityLogScopeTests`, `NfrTimingDevBindingTests` |
| تخطيط (غير رسمي) | `backend-current.md`, `backend-context.md`, `backend-progress.md` |
| تقارير | `BACKEND-SOFTWARE-COMPLETION-PLAN.md`, `docs/reports/backend/BE-T-*-report.md` |

## 4. الاختبارات الفعلية

| الأمر | النتيجة |
|-------|---------|
| `dotnet build Backend.sln` (بعد restore مستخدم) | **Succeeded** (API + Infrastructure + IntegrationTests) |
| `dotnet test Application.Tests` | **Passed** (تشغيل سابق في الجلسة: 134+؛ بعد الإضافات: يشمل `ObservabilityLogScopeTests`, `NfrTimingDevBindingTests`) |
| `dotnet test API.IntegrationTests` (--no-build) | **189 Passed, 2 Failed** — `LiveMqttBrokerIntegrationTests` (بيئة Broker؛ **ليس** إثبات G1) |
| `OperationalRetentionTests` | **Passed** |
| `Mute_Command_Ack_Sets_MutedAt_Without_Ending_Alarm` | **Passed** (تشغيل مفلتر) |
| `Worker_Probes_Return_Healthy_With_Disabled_Flags` | **Passed** (ضمن المجموعة المفلترة) |

## 5. مراجعة أمنية

- لم يُضف أسرار إلى Git؛ `appsettings.json` يبقى بلا مفاتيح JWT/FCM.
- نطاقات السجل تستخدم `deviceId` / `messageId` / `IdempotencyKey` كخصائص مسمّاة دون تضمين قيم حساسة؛ `ObservabilityLogScopeTests` يفحص عدم ظهور رموز أسرار نموذجية في النص المسلسل.
- الاحتفاظ لا يمسح ملكيات أو أجهزة — يقتصر على صفوف تشغيلية منتهية/قديمة.
- عزل الملكية: بلا تغيير على بوابات الملكية.

## 6. فجوات متبقية

### A) برمجية (يمكن لاحقاً في Backend)

- ربط `NfrTimingOptions` بتسجيل الجهاز عند اعتماد D-03 (تجنباً للازدواج مع قيم الصف).
- correlation في `AlarmEventIngestService` (اختياري؛ الأمر/command/outbox مغطّى).
- إصلاح/تثبيت اختبارات MQTT الحي عند غياب Broker (Skip صريح vs Fail) — حالياً 2 فشل في انحدار كامل.

### B) خارجية / موافقة

- اعتماد G1 وإغلاق T-05…T-08 إنتاجياً.
- Mosquitto حي + محوّل وارد ACK.
- D-03 قيم NFR-008.
- D-06 تحقق تشغيلي + جدولة retention على staging.
- `APPROVE TASK CLOSURE: BE-T-XX` لكل بطاقة.

## 7. G0 / G1 / G2

**بلا تغيير** — MQTT/FCM إنتاجي معطّل؛ لا اعتماد عقود.

## 8. العدّادات

Backend **5/13** · نظام **27/50** — **بلا تغيير**.

## 9. توصيات الإغلاق (مجمّعة)

استخدم موافقة منفصلة لكل بطاقة عند الجاهزية — لا تُنفَّذ آلياً:

- **T-05…T-08:** بعد G1 + موافقتك.
- **T-10:** بعد Broker حي + matrix G2 staging.
- **T-11:** بعد staging/أسرار ops.
- **T-12:** بعد D-06 تشغيلي مع ops.
- **T-13:** بعد D-03 من ESP/مالك.

## 10. دروس هندسية

1. **MutedAt:** ACK ناجح لـ `MUTE_ALARM` يجب أن يحدّث `alarm_events.muted_at` دون تغيير `status` من `ACTIVE` — يفصل كتم الصفارة عن `alarmPhase=ENDED` (`DeviceInboundTelemetryService.TryRecordMuteAcknowledgementAsync`).
2. **Correlation:** استخدام `BeginScope(Dictionary<string,object>)` أفضل من تضمين المعرّفات في نص الرسالة لأنه يسمح بالتصفية في أنظمة السجل دون regex.
3. **Retention:** `ExecuteDeleteAsync` بترتيب notifications → alarms → history → commands يحترم RESTRICT دون CASCADE على الملكية.

---

تفاصيل البطاقات: `docs/reports/backend/BE-T-05-report.md` … `BE-T-13-report.md`.