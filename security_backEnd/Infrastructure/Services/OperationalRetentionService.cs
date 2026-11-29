using Application.Interfaces.Services;
using Application.Options;
using Domain.Constants;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Infrastructure.Services;

/// <summary>
/// Time-based purge for operational tables only (BE-T-12). Never deletes devices, ownership rows, or accounts.
/// </summary>
public sealed class OperationalRetentionService : IOperationalRetentionService
{
    private static readonly string[] TerminalCommandStatuses =
    [
        DbStatusCodes.CommandStatus.Executed,
        DbStatusCodes.CommandStatus.Rejected,
        DbStatusCodes.CommandStatus.TimedOut,
        DbStatusCodes.CommandStatus.Cancelled
    ];

    private readonly AppDbContext _db;
    private readonly IOptionsMonitor<OperationalRetentionOptions> _options;
    private readonly ILogger<OperationalRetentionService> _logger;

    public OperationalRetentionService(
        AppDbContext db,
        IOptionsMonitor<OperationalRetentionOptions> options,
        ILogger<OperationalRetentionService> logger)
    {
        _db = db;
        _options = options;
        _logger = logger;
    }

    public async Task<OperationalRetentionResult> PurgeEligibleOperationalRowsAsync(CancellationToken ct = default)
    {
        var days = Math.Clamp(_options.CurrentValue.OperationalRetentionDays, 1, 3650);
        var cutoff = DateTimeOffset.UtcNow.AddDays(-days);
        using var _ = _logger.BeginScope(new Dictionary<string, object> { ["retentionCutoff"] = cutoff });

        await using var tx = await _db.Database.BeginTransactionAsync(ct);
        try
        {
            var alarmsRemoved = await PurgeEndedAlarmsAsync(cutoff, ct);
            var commandsRemoved = await PurgeTerminalCommandsAsync(cutoff, ct);
            var auditRemoved = await _db.AuditLogs
                .Where(a => a.OccurredAt < cutoff)
                .ExecuteDeleteAsync(ct);

            await tx.CommitAsync(ct);

            _logger.LogInformation(
                "Operational retention purge completed. Alarms={Alarms} Commands={Commands} Audit={Audit}",
                alarmsRemoved,
                commandsRemoved,
                auditRemoved);

            return new OperationalRetentionResult
            {
                AlarmEventsRemoved = alarmsRemoved,
                CommandsRemoved = commandsRemoved,
                AuditLogsRemoved = auditRemoved,
                Cutoff = cutoff
            };
        }
        catch
        {
            await tx.RollbackAsync(ct);
            throw;
        }
    }

    private async Task<int> PurgeEndedAlarmsAsync(DateTimeOffset cutoff, CancellationToken ct)
    {
        var alarmIds = await _db.AlarmEvents
            .AsNoTracking()
            .Where(a =>
                a.Status == AlarmEventDraft.AlarmPhase.Ended
                && a.EndedReceivedAt != null
                && a.EndedReceivedAt < cutoff)
            .Select(a => a.Id)
            .ToListAsync(ct);

        if (alarmIds.Count == 0)
            return 0;

        await _db.NotificationDeliveries
            .Where(d => _db.Notifications.Any(n =>
                n.Id == d.NotificationId && n.AlarmEventId != null && alarmIds.Contains(n.AlarmEventId.Value)))
            .ExecuteDeleteAsync(ct);

        await _db.Notifications
            .Where(n => n.AlarmEventId != null && alarmIds.Contains(n.AlarmEventId.Value))
            .ExecuteDeleteAsync(ct);

        return await _db.AlarmEvents
            .Where(a => alarmIds.Contains(a.Id))
            .ExecuteDeleteAsync(ct);
    }

    private async Task<int> PurgeTerminalCommandsAsync(DateTimeOffset cutoff, CancellationToken ct)
    {
        var commandIds = await _db.DeviceCommands
            .AsNoTracking()
            .Where(c => c.CreatedAt < cutoff && TerminalCommandStatuses.Contains(c.Status))
            .Select(c => c.Id)
            .ToListAsync(ct);

        if (commandIds.Count == 0)
            return 0;

        await _db.CommandStatusHistory
            .Where(h => commandIds.Contains(h.CommandId))
            .ExecuteDeleteAsync(ct);

        await _db.OutboxMessages
            .Where(o => commandIds.Contains(o.AggregateId))
            .ExecuteDeleteAsync(ct);

        return await _db.DeviceCommands
            .Where(c => commandIds.Contains(c.Id))
            .ExecuteDeleteAsync(ct);
    }
}