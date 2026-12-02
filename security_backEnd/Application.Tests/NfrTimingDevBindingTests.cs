using Domain.Constants;

namespace Application.Tests;

/// <summary>
/// BE-T-13 harness: asserts owner-approved v1 D-03 / NFR-008 constants (2026-12-02).
/// See docs/reports/backend/D-03-NFR-008-OWNER-APPROVAL.md. Does not close BE-T-13 or G1.
/// </summary>
public sealed class NfrTimingDevBindingTests
{
    [Fact]
    public void V1_Command_Ack_Timeout_Is_Ten_Seconds()
    {
        Assert.Equal(10, ApprovedDeviceSettings.CommandTimeoutSeconds);
    }

    [Fact]
    public void V1_Heartbeat_Timeout_Is_One_Hour_And_Distinct_From_Ack_Timeout()
    {
        Assert.True(ApprovedDeviceSettings.HeartbeatTimeoutSeconds > ApprovedDeviceSettings.CommandTimeoutSeconds);
        Assert.Equal(3600, ApprovedDeviceSettings.HeartbeatTimeoutSeconds);
    }

    [Fact]
    public void V1_Defaults_Keep_Command_Ttl_Distinct_From_Ack_Timeout()
    {
        Assert.Equal(30_000, ApprovedDeviceSettings.TestDurationMs);
        Assert.Equal(120, ApprovedDeviceSettings.DefaultCommandTtlSeconds);
        Assert.Equal(64, ApprovedDeviceSettings.DefaultEventBufferCapacity);
        Assert.True(ApprovedDeviceSettings.DefaultCommandTtlSeconds > ApprovedDeviceSettings.CommandTimeoutSeconds);
    }
}
