namespace Application.Logging;

/// <summary>
/// OPS-T-05 / BE-T-11: named <see cref="Microsoft.Extensions.Logging.ILogger"/> scopes for correlation.
/// Uses existing wire fields only (<c>messageId</c>, <c>IdempotencyKey</c>, <c>deviceId</c>).
/// </summary>
public static class ObservabilityLogScopes
{
    public static IDisposable BeginDeviceMessage(
        Microsoft.Extensions.Logging.ILogger logger,
        Guid deviceId,
        Guid messageId)
        => logger.BeginScope(new Dictionary<string, object>
        {
            ["deviceId"] = deviceId,
            ["messageId"] = messageId
        }) ?? NullScope.Instance;

    public static IDisposable BeginOwnerCommand(
        Microsoft.Extensions.Logging.ILogger logger,
        Guid deviceId,
        Guid idempotencyKey,
        Guid commandId)
        => logger.BeginScope(new Dictionary<string, object>
        {
            ["deviceId"] = deviceId,
            ["IdempotencyKey"] = idempotencyKey,
            ["commandId"] = commandId
        }) ?? NullScope.Instance;

    public static IDisposable BeginOutboxCommand(
        Microsoft.Extensions.Logging.ILogger logger,
        Guid deviceId,
        Guid? idempotencyKey,
        Guid commandId,
        Guid outboxId)
        => logger.BeginScope(new Dictionary<string, object>
        {
            ["deviceId"] = deviceId,
            ["IdempotencyKey"] = idempotencyKey ?? Guid.Empty,
            ["commandId"] = commandId,
            ["outboxId"] = outboxId
        }) ?? NullScope.Instance;

    private sealed class NullScope : IDisposable
    {
        public static readonly NullScope Instance = new();
        public void Dispose() { }
    }
}