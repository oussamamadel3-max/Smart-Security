using Application.Common.Devices;
using Application.Options;
using Domain.Constants;

namespace Application.Tests;

public sealed class NfrTimingValuesTests
{
    [Fact]
    public void Empty_Options_Resolve_To_Owner_Approved_V1_Defaults()
    {
        var options = new NfrTimingOptions();
        Assert.Equal(ApprovedDeviceSettings.CommandTimeoutSeconds, NfrTimingValues.CommandTimeoutSeconds(options));
        Assert.Equal(ApprovedDeviceSettings.HeartbeatTimeoutSeconds, NfrTimingValues.HeartbeatTimeoutSeconds(options));
        Assert.Equal(ApprovedDeviceSettings.TestDurationMs, NfrTimingValues.TestSirenDurationMs(options));
        Assert.Equal(ApprovedDeviceSettings.DefaultEventBufferCapacity, NfrTimingValues.EventBufferCapacity(options));
        Assert.Equal(ApprovedDeviceSettings.DefaultCommandTtlSeconds, NfrTimingValues.CommandTtlSeconds(options));
        Assert.True(NfrTimingValues.CommandTtlSeconds(options) > NfrTimingValues.CommandTimeoutSeconds(options));
    }

    [Fact]
    public void Configured_Positive_Values_Override_Defaults()
    {
        var options = new NfrTimingOptions
        {
            CommandTimeoutSeconds = 15,
            HeartbeatTimeoutSeconds = 7200,
            TestSirenDurationMs = 45_000,
            EventBufferCapacity = 128,
            CommandTtlSeconds = 180
        };

        Assert.Equal(15, NfrTimingValues.CommandTimeoutSeconds(options));
        Assert.Equal(7200, NfrTimingValues.HeartbeatTimeoutSeconds(options));
        Assert.Equal(45_000, NfrTimingValues.TestSirenDurationMs(options));
        Assert.Equal(128, NfrTimingValues.EventBufferCapacity(options));
        Assert.Equal(180, NfrTimingValues.CommandTtlSeconds(options));
    }

    [Fact]
    public void Non_Positive_Configured_Values_Fall_Back_To_Defaults()
    {
        var options = new NfrTimingOptions
        {
            CommandTimeoutSeconds = 0,
            HeartbeatTimeoutSeconds = -1,
            EventBufferCapacity = 0,
            CommandTtlSeconds = -5
        };

        Assert.Equal(ApprovedDeviceSettings.CommandTimeoutSeconds, NfrTimingValues.CommandTimeoutSeconds(options));
        Assert.Equal(ApprovedDeviceSettings.HeartbeatTimeoutSeconds, NfrTimingValues.HeartbeatTimeoutSeconds(options));
        Assert.Equal(ApprovedDeviceSettings.DefaultEventBufferCapacity, NfrTimingValues.EventBufferCapacity(options));
        Assert.Equal(ApprovedDeviceSettings.DefaultCommandTtlSeconds, NfrTimingValues.CommandTtlSeconds(options));
    }
}
