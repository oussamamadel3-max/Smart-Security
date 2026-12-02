using Application.Options;
using Domain.Constants;

namespace Application.Common.Devices;

/// <summary>
/// Resolves effective owner-approved D-03 / NFR-008 v1 timing and capacity values.
/// Configuration overlays (<see cref="NfrTimingOptions"/>) win when set; otherwise <see cref="ApprovedDeviceSettings"/>.
/// </summary>
public static class NfrTimingValues
{
    public static int CommandTimeoutSeconds(NfrTimingOptions? options) =>
        PositiveOrDefault(options?.CommandTimeoutSeconds, ApprovedDeviceSettings.CommandTimeoutSeconds);

    public static int HeartbeatTimeoutSeconds(NfrTimingOptions? options) =>
        PositiveOrDefault(options?.HeartbeatTimeoutSeconds, ApprovedDeviceSettings.HeartbeatTimeoutSeconds);

    public static int TestSirenDurationMs(NfrTimingOptions? options) =>
        PositiveOrDefault(options?.TestSirenDurationMs, ApprovedDeviceSettings.TestDurationMs);

    public static int EventBufferCapacity(NfrTimingOptions? options) =>
        PositiveOrDefault(options?.EventBufferCapacity, ApprovedDeviceSettings.DefaultEventBufferCapacity);

    public static int CommandTtlSeconds(NfrTimingOptions? options) =>
        PositiveOrDefault(options?.CommandTtlSeconds, ApprovedDeviceSettings.DefaultCommandTtlSeconds);

    private static int PositiveOrDefault(int? configured, int fallback) =>
        configured is > 0 ? configured.Value : fallback;
}
