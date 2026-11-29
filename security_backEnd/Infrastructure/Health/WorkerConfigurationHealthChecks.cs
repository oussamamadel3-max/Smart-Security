using Application.Options;
using Microsoft.Extensions.Diagnostics.HealthChecks;
using Microsoft.Extensions.Options;

namespace Infrastructure.Health;

public sealed class MqttOutboxWorkerHealthCheck : IHealthCheck
{
    private readonly IOptionsMonitor<MqttOutboxOptions> _options;

    public MqttOutboxWorkerHealthCheck(IOptionsMonitor<MqttOutboxOptions> options) => _options = options;

    public Task<HealthCheckResult> CheckHealthAsync(
        HealthCheckContext context,
        CancellationToken cancellationToken = default)
    {
        var enabled = _options.CurrentValue.Enabled;
        return Task.FromResult(HealthCheckResult.Healthy(
            enabled
                ? "MQTT outbox worker enabled (poll configured; live publish still G1/ops gated)"
                : "MQTT outbox worker disabled by configuration",
            new Dictionary<string, object> { ["worker"] = "mqtt-outbox", ["enabled"] = enabled }));
    }
}

public sealed class MqttInboundWorkerHealthCheck : IHealthCheck
{
    private readonly IOptionsMonitor<MqttInboundOptions> _options;

    public MqttInboundWorkerHealthCheck(IOptionsMonitor<MqttInboundOptions> options) => _options = options;

    public Task<HealthCheckResult> CheckHealthAsync(
        HealthCheckContext context,
        CancellationToken cancellationToken = default)
    {
        var enabled = _options.CurrentValue.Enabled;
        return Task.FromResult(HealthCheckResult.Healthy(
            enabled
                ? "MQTT inbound worker enabled (subscription adapter must be wired for live ingest)"
                : "MQTT inbound worker disabled by configuration",
            new Dictionary<string, object> { ["worker"] = "mqtt-inbound", ["enabled"] = enabled }));
    }
}

public sealed class FcmWorkerHealthCheck : IHealthCheck
{
    private readonly IOptionsMonitor<FcmOptions> _options;

    public FcmWorkerHealthCheck(IOptionsMonitor<FcmOptions> options) => _options = options;

    public Task<HealthCheckResult> CheckHealthAsync(
        HealthCheckContext context,
        CancellationToken cancellationToken = default)
    {
        var enabled = _options.CurrentValue.Enabled;
        var provider = _options.CurrentValue.Provider ?? FcmOptions.ProviderFake;
        return Task.FromResult(HealthCheckResult.Healthy(
            enabled
                ? $"FCM worker enabled (provider={provider}; production Firebase gated separately)"
                : "FCM worker disabled by configuration",
            new Dictionary<string, object>
            {
                ["worker"] = "fcm",
                ["enabled"] = enabled,
                ["provider"] = provider
            }));
    }
}

public sealed class OperationalRetentionWorkerHealthCheck : IHealthCheck
{
    private readonly IOptionsMonitor<OperationalRetentionOptions> _options;

    public OperationalRetentionWorkerHealthCheck(IOptionsMonitor<OperationalRetentionOptions> options) =>
        _options = options;

    public Task<HealthCheckResult> CheckHealthAsync(
        HealthCheckContext context,
        CancellationToken cancellationToken = default)
    {
        var opts = _options.CurrentValue;
        return Task.FromResult(HealthCheckResult.Healthy(
            opts.Enabled
                ? $"Operational retention worker enabled (days={opts.OperationalRetentionDays})"
                : "Operational retention worker disabled by configuration",
            new Dictionary<string, object>
            {
                ["worker"] = "operational-retention",
                ["enabled"] = opts.Enabled,
                ["retentionDays"] = opts.OperationalRetentionDays
            }));
    }
}