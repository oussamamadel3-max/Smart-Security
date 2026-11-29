import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:security_mobile/features/devices/domain/entities/device_indicators_entity.dart';
import 'package:security_mobile/features/devices/domain/entities/owner_device_entity.dart';
import 'package:security_mobile/features/devices/presentation/widgets/device_card.dart';
import 'package:smart_security_app_core/smart_security_app_core.dart';

Widget _localized(Widget child) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: kSupportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('FAULT health displays healthCode and S1 warning qualification', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localized(
        const DeviceCard(
          device: OwnerDeviceEntity(
            deviceId: 'dev-1',
            displayName: 'منزل الاختبار',
            ownershipStatus: OwnershipStatus.active,
            ownershipVersion: 1,
            confirmedOwnershipVersion: 1,
            awaitingOwnershipAck: false,
            canControl: true,
            linkStatusMessage: '',
            indicators: DeviceIndicatorsEntity(
              connection: ConnectionStatus.online,
              arm: ArmStatus.armed,
              siren: SirenStatus.off,
              health: DiagnosticStatus.fault,
              healthCode: 'CONFIG_CORRUPT',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('عطل في العتاد (CONFIG_CORRUPT)'), findsOneWidget);
    expect(find.text('حماية غير مؤكدة'), findsOneWidget);
    expect(
      find.text(
        'عطل مسجّل في العتاد — لا تُعامل الحماية كمؤكدة حتى فحص الجهاز وإصلاحه.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('HEALTHY armed online card does not show unconfirmed protection', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localized(
        const DeviceCard(
          device: OwnerDeviceEntity(
            deviceId: 'dev-2',
            displayName: 'منزل سليم',
            ownershipStatus: OwnershipStatus.active,
            ownershipVersion: 1,
            confirmedOwnershipVersion: 1,
            awaitingOwnershipAck: false,
            canControl: true,
            linkStatusMessage: '',
            indicators: DeviceIndicatorsEntity(
              connection: ConnectionStatus.online,
              arm: ArmStatus.armed,
              siren: SirenStatus.off,
              health: DiagnosticStatus.healthy,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('العتاد سليم'), findsOneWidget);
    expect(find.text('حماية غير مؤكدة'), findsNothing);
  });
}
