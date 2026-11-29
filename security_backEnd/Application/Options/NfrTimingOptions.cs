namespace Application.Options;

/// <summary>
/// Slot for approved <c>D-03</c> / NFR-008 timing values. Null members mean "not supplied from configuration";
/// device rows keep values set at registration (development seeds use <see cref="Domain.Constants.ApprovedDeviceSettings"/>).
/// Do not treat unset options as production defaults.
/// </summary>
public sealed class NfrTimingOptions
{
    public const string SectionName = "NfrTiming";

    public int? CommandTimeoutSeconds { get; set; }

    public int? HeartbeatTimeoutSeconds { get; set; }

    public int? TestSirenDurationMs { get; set; }

    public int? EventBufferCapacity { get; set; }
}