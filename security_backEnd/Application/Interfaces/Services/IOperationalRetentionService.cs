namespace Application.Interfaces.Services;

/// <summary>
/// Purges operational history past the configured retention window without CASCADE on ownership/device rows.
/// </summary>
public interface IOperationalRetentionService
{
    /// <summary>Deletes eligible rows older than the retention cutoff. Returns counts per category.</summary>
    Task<OperationalRetentionResult> PurgeEligibleOperationalRowsAsync(CancellationToken ct = default);
}

public sealed class OperationalRetentionResult
{
    public int AlarmEventsRemoved { get; init; }
    public int CommandsRemoved { get; init; }
    public int AuditLogsRemoved { get; init; }
    public DateTimeOffset Cutoff { get; init; }
}