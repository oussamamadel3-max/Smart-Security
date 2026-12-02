namespace Domain.Constants;

/// <summary>
/// Owner-approved v1 NFR-008 / D-03 timers (2026-12-02).
/// ACK timeout is CommandTimeoutSeconds and must not be confused with per-device Command TTL (v1 default 120s).
/// Event buffer capacity v1 default is 64 per registration. See docs/reports/backend/D-03-NFR-008-OWNER-APPROVAL.md.
/// </summary>
public static class ApprovedDeviceSettings
{
    public const int TestDurationMs = 30_000;
    public const int HeartbeatTimeoutSeconds = 3600;
    public const int CommandTimeoutSeconds = 10;
    /// <summary>v1 default command TTL seconds (positive; per-device settings may store the same value).</summary>
    public const int DefaultCommandTtlSeconds = 120;
    /// <summary>v1 default local event buffer capacity (per-device settings).</summary>
    public const int DefaultEventBufferCapacity = 64;
    public const long InitialSettingsVersion = 1;
}
