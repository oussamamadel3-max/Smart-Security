namespace Application.Options;

/// <summary>
/// Optional configuration overlay for owner-approved <c>D-03</c> / NFR-008 v1 values.
/// Null members fall back to <see cref="Domain.Constants.ApprovedDeviceSettings"/>.
/// Committed <c>appsettings.json</c> keeps this section empty; bind via environment/User Secrets when overriding.
/// </summary>
public sealed class NfrTimingOptions
{
    public const string SectionName = "NfrTiming";

    /// <summary>ACK timeout seconds (≠ command TTL).</summary>
    public int? CommandTimeoutSeconds { get; set; }

    /// <summary>Offline classification heartbeat window seconds.</summary>
    public int? HeartbeatTimeoutSeconds { get; set; }

    /// <summary>Test siren duration milliseconds.</summary>
    public int? TestSirenDurationMs { get; set; }

    /// <summary>v1 approved event buffer capacity (registration must match).</summary>
    public int? EventBufferCapacity { get; set; }

    /// <summary>v1 approved command TTL seconds (≠ ACK timeout; registration must match).</summary>
    public int? CommandTtlSeconds { get; set; }
}
