import 'package:flutter_test/flutter_test.dart';
import 'package:smart_security_app_core/smart_security_app_core.dart';

void main() {
  test('confirmed protected requires online + armed + healthy', () {
    const ok = DeviceSafetyPresentation(
      connection: ConnectionStatus.online,
      arm: ArmStatus.armed,
      health: DiagnosticStatus.healthy,
    );
    expect(ok.isConfirmedProtected, isTrue);
    expect(ok.hasDiagnosticUncertainty, isFalse);
    expect(ok.isProtectionUnconfirmed, isFalse);

    const fault = DeviceSafetyPresentation(
      connection: ConnectionStatus.online,
      arm: ArmStatus.armed,
      health: DiagnosticStatus.fault,
      healthCode: ' CONFIG_CORRUPT ',
    );
    expect(fault.isConfirmedProtected, isFalse);
    expect(fault.hasDiagnosticUncertainty, isTrue);
    expect(fault.isProtectionUnconfirmed, isTrue);
    expect(fault.normalizedHealthCode, 'CONFIG_CORRUPT');

    const unknownHealth = DeviceSafetyPresentation(
      connection: ConnectionStatus.online,
      arm: ArmStatus.armed,
      health: DiagnosticStatus.unknown,
    );
    expect(unknownHealth.isConfirmedProtected, isFalse);
    expect(unknownHealth.hasDiagnosticUncertainty, isTrue);
    expect(unknownHealth.isProtectionUnconfirmed, isTrue);

    const offlineArmed = DeviceSafetyPresentation(
      connection: ConnectionStatus.offline,
      arm: ArmStatus.armed,
      health: DiagnosticStatus.healthy,
    );
    expect(offlineArmed.isConfirmedProtected, isFalse);
    expect(offlineArmed.hasDiagnosticUncertainty, isFalse);
  });

  test('blank healthCode normalizes to null', () {
    const p = DeviceSafetyPresentation(
      connection: ConnectionStatus.online,
      arm: ArmStatus.disarmed,
      health: DiagnosticStatus.healthy,
      healthCode: '   ',
    );
    expect(p.normalizedHealthCode, isNull);
  });
}
