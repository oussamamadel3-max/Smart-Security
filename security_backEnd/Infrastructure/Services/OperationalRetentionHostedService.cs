using Application.Interfaces.Services;
using Application.Options;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Infrastructure.Services;

/// <summary>
/// Optional scheduled retention purge. Disabled unless <see cref="OperationalRetentionOptions.Enabled"/> is true.
/// </summary>
public sealed class OperationalRetentionHostedService : BackgroundService
{
    private readonly IServiceScopeFactory _scopes;
    private readonly IOptionsMonitor<OperationalRetentionOptions> _options;
    private readonly ILogger<OperationalRetentionHostedService> _logger;

    public OperationalRetentionHostedService(
        IServiceScopeFactory scopes,
        IOptionsMonitor<OperationalRetentionOptions> options,
        ILogger<OperationalRetentionHostedService> logger)
    {
        _scopes = scopes;
        _options = options;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (!_options.CurrentValue.Enabled)
        {
            _logger.LogInformation(
                "Operational retention worker is disabled (OperationalRetention:Enabled=false).");
            try
            {
                await Task.Delay(Timeout.Infinite, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
            }

            return;
        }

        var pollHours = Math.Clamp(_options.CurrentValue.PollIntervalHours, 1, 168);
        var delay = TimeSpan.FromHours(pollHours);

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await using var scope = _scopes.CreateAsyncScope();
                var retention = scope.ServiceProvider.GetRequiredService<IOperationalRetentionService>();
                await retention.PurgeEligibleOperationalRowsAsync(stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Operational retention cycle failed.");
            }

            try
            {
                await Task.Delay(delay, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
        }
    }
}