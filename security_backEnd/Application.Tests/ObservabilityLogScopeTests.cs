using Application.Logging;
using Microsoft.Extensions.Logging;

namespace Application.Tests;

public sealed class ObservabilityLogScopeTests
{
    private static readonly string[] SecretTokens =
    [
        "SigningKey",
        "refresh",
        "MqttSecret",
        "service-account",
        "FCM_SERVER"
    ];

    [Fact]
    public void Owner_Command_Scope_Uses_Named_Properties_And_Excludes_Secrets()
    {
        var sink = new ScopeCapturingLogger();
        var logger = new LoggerFactory(new[] { sink }).CreateLogger("test");
        var deviceId = Guid.NewGuid();
        var idem = Guid.NewGuid();
        var commandId = Guid.NewGuid();

        using (ObservabilityLogScopes.BeginOwnerCommand(logger, deviceId, idem, commandId))
        {
            logger.LogInformation("owner command accepted");
        }

        Assert.NotNull(sink.LastScope);
        Assert.Equal(deviceId, sink.LastScope!["deviceId"]);
        Assert.Equal(idem, sink.LastScope["IdempotencyKey"]);
        Assert.Equal(commandId, sink.LastScope["commandId"]);

        var serialized = string.Join('|', sink.LastScope.Select(kv => $"{kv.Key}={kv.Value}"));
        foreach (var token in SecretTokens)
            Assert.DoesNotContain(token, serialized, StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public void Device_Message_Scope_Uses_DeviceId_And_MessageId_Without_Secrets()
    {
        var sink = new ScopeCapturingLogger();
        var logger = new LoggerFactory(new[] { sink }).CreateLogger("test");
        var deviceId = Guid.NewGuid();
        var messageId = Guid.NewGuid();

        using (ObservabilityLogScopes.BeginDeviceMessage(logger, deviceId, messageId))
        {
            logger.LogInformation("device message processed");
        }

        Assert.NotNull(sink.LastScope);
        Assert.Equal(deviceId, sink.LastScope!["deviceId"]);
        Assert.Equal(messageId, sink.LastScope["messageId"]);

        var serialized = string.Join('|', sink.LastScope.Select(kv => $"{kv.Key}={kv.Value}"));
        foreach (var token in SecretTokens)
            Assert.DoesNotContain(token, serialized, StringComparison.OrdinalIgnoreCase);
    }

    private sealed class ScopeCapturingLogger : ILoggerProvider
    {
        public IDictionary<string, object>? LastScope { get; private set; }

        public ILogger CreateLogger(string categoryName) => new CapturingLogger(this);

        public void Dispose() { }

        private sealed class CapturingLogger(ScopeCapturingLogger root) : ILogger
        {
            public IDisposable BeginScope<TState>(TState state) where TState : notnull
            {
                if (state is IEnumerable<KeyValuePair<string, object>> scope)
                    root.LastScope = scope.ToDictionary(kv => kv.Key, kv => kv.Value);
                return NullScope.Instance;
            }

            public bool IsEnabled(LogLevel logLevel) => true;

            public void Log<TState>(
                LogLevel logLevel,
                EventId eventId,
                TState state,
                Exception? exception,
                Func<TState, Exception?, string> formatter)
            {
            }

            private sealed class NullScope : IDisposable
            {
                public static readonly NullScope Instance = new();
                public void Dispose() { }
            }
        }
    }
}