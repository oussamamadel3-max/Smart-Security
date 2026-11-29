import 'device_status_codes.dart';

/// Composite S1 safety presentation policy shared by Mobile and Web (`DEP-FLUT-01`).
///
/// Prevents presenting a device as "confirmed protected" when hardware health
/// is [DiagnosticStatus.fault] or [DiagnosticStatus.unknown], when arm state is
/// [ArmStatus.unknown], or when connectivity is not [ConnectionStatus.online].
class DeviceSafetyPresentation {
  const DeviceSafetyPresentation({
    required this.connection,
    required this.arm,
    required this.health,
    this.healthCode,
  });

  final ConnectionStatus connection;
  final ArmStatus arm;
  final DiagnosticStatus health;
  final String? healthCode;

  /// Trimmed non-empty diagnostic code reported by the device, if any.
  String? get normalizedHealthCode {
    final trimmed = healthCode?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  /// True only when online, armed, and hardware diagnostics report healthy.
  bool get isConfirmedProtected =>
      connection == ConnectionStatus.online &&
      arm == ArmStatus.armed &&
      health == DiagnosticStatus.healthy;

  /// True when S1 requires warning about faulted or unconfirmed diagnostics.
  bool get hasDiagnosticUncertainty =>
      health == DiagnosticStatus.fault || health == DiagnosticStatus.unknown;

  /// True when protection cannot be treated as confirmed under S1.
  bool get isProtectionUnconfirmed =>
      hasDiagnosticUncertainty || arm == ArmStatus.unknown;
}
