# security_mobile

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## تشغيل محلي على جهاز Android حقيقي ضد Backend محلي

المشروع يستخدم نكهات Gradle (`android/app/build.gradle.kts`): `dev` / `staging` / `prod`.
`flutter run` **بدون** `--flavor` يحاول بناء الثلاث نكهات معاً عبر `assembleDebug` العام ولا
يعرف أيّ APK يثبِّت، فيفشل بـ"Gradle build failed to produce an .apk file" — مرّر `--flavor`
دائماً.

لربط جهاز حقيقي متصل بالـUSB بالـBackend العامل على جهاز التطوير (`http://127.0.0.1:5080`):

```powershell
adb reverse tcp:5080 tcp:5080
flutter run -d <device-id> --flavor dev --dart-define=APP_ENV=dev --dart-define=API_BASE_URL=http://127.0.0.1:5080
```

`<device-id>` من `flutter devices` أو `adb devices -l`. التفاصيل والنتائج الكاملة لأول تحقق بهذا
المسار: `../docs/reports/ops/LOCAL-LIVE-MQTT-AND-CLIENTS-VERIFICATION-2026-12-02.md`.
