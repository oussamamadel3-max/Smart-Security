using Domain.Constants;

namespace Application.Tests;

/// <summary>
/// BE-T-13: proves the local timing measurement harness uses development values only — not production D-03 claims.
/// </summary>
public sealed class NfrTimingDevBindingTests
{
    [Fact]
    public void Development_Command_Timeout_Is_Ten_Seconds_For_Local_Tests()
    {
        Assert.Equal(10, ApprovedDeviceSettings.CommandTimeoutSeconds);
    }

    [Fact]
    public void Development_Heartbeat_Timeout_Is_Configured_Without_Production_Capacity_Claim()
    {
        Assert.True(ApprovedDeviceSettings.HeartbeatTimeoutSeconds > ApprovedDeviceSettings.CommandTimeoutSeconds);
        Assert.Equal(3600, ApprovedDeviceSettings.HeartbeatTimeoutSeconds);
    }
}