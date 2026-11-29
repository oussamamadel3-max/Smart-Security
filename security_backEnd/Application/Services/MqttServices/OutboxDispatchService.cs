using Application.Interfaces;
using Application.Interfaces.Repositories;
using Application.Interfaces.Services;
using Application.Logging;
using Application.Options;
using Domain.Constants;
using Domain.Entities.Commands;
using Domain.Entities.Operations;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Application.Services.MqttServices;

/// <summary>
/// Dispatches durable outbox command publishes and marks ACK timeouts.
/// Live broker publish stays behind <see cref="MqttOutboxOptions.Enabled"/> / G1.
/// </summary>
public sealed class OutboxDispatchService : IOutboxDispatchService
{
    private readonly IDeviceCommandRepository _commands;
    private readonly IDeviceRepository _devices;
    private readonly IAlarmEventRepository _alarms;
    private readonly IUnitOfWork _uow;
    private readonly IMqttOutboundPublisher _publisher;
    private readonly IOptionsMonitor<MqttOutboxOptions> _options;
    private readonly ILogger<OutboxDispatchService> _logger;

    public OutboxDispatchService(
        IDeviceCommandRepository commands,
        IDeviceRepository devices,
        IAlarmEventRepository alarms,
        IUnitOfWork uow,
        IMqttOutboundPublisher publisher,
        IOptionsMonitor<MqttOutboxOptions> options,
        ILogger<OutboxDispatchService> logger)
    {
        _commands = commands;
        _devices = devices;
        _alarms = alarms;
        _uow = uow;
        _publisher = publisher;
        _options = options;
        _logger = logger;
    }

    public Task<int> DispatchPendingCommandsAsync(CancellationToken ct = default)
        => DispatchOutboxBatchAsync(ExecuteCommandDraft.OutboxPublishMessageType, ProcessOneAsync, ct);

    public Task<int> DispatchPendingEventPersistedAsync(CancellationToken ct = default)
        => DispatchOutboxBatchAsync(EventPersistedDraft.OutboxPublishMessageType, ProcessEventPersistedAsync, ct);

    public Task<int> DispatchPendingOwnershipSyncAsync(CancellationToken ct = default)
        => DispatchOutboxBatchAsync(OwnershipSyncDraft.OutboxPublishMessageType, ProcessOwnershipSyncAsync, ct);

    private async Task<int> DispatchOutboxBatchAsync(
        string messageType,
        Func<OutboxMessage, MqttOutboxOptions, CancellationToken, Task<bool>> processRowAsync,
        CancellationToken ct)
    {
        var opts = _options.CurrentValue;
        var batchSize = Math.Clamp(opts.BatchSize, 1, 100);
        var now = DateTimeOffset.UtcNow;

        var candidates = await _commands.ListPendingPublishBatchAsync(
            messageType,
            now,
            batchSize,
            ct);

        if (candidates.Count == 0)
            return 0;

        var handled = 0;
        foreach (var candidate in candidates)
        {
            _uow.ClearChangeTracker();
            await using var tx = await _uow.BeginTransactionAsync(ct);
            try
            {
                if (await processRowAsync(candidate, opts, ct))
                    handled++;

                await _uow.SaveChangesAsync(ct);
                await tx.CommitAsync(ct);
            }
            catch
            {
                await tx.RollbackAsync(ct);
                throw;
            }
        }

        _uow.ClearChangeTracker();
        return handled;
    }

    public async Task<int> MarkTimedOutCommandsAsync(CancellationToken ct = default)
    {
        var now = DateTimeOffset.UtcNow;
        await using var tx = await _uow.BeginTransactionAsync(ct);
        try
        {
            var due = await _commands.ListPendingPastAckTimeoutAsync(now, limit: 50, ct);
            var marked = 0;

            foreach (var candidate in due)
            {
                var command = await _commands.GetByIdForUpdateAsync(candidate.Id, ct);
                if (command is null || command.Status != DbStatusCodes.CommandStatus.Pending)
                    continue;

                var settings = await _devices.GetSettingsAsync(command.DeviceId, ct);
                if (settings is null)
                    continue;

                var anchor = command.SentAt ?? command.CreatedAt;
                if (now < anchor.AddSeconds(settings.CommandTimeoutSeconds))
                    continue;

                var from = command.Status;
                command.Status = DbStatusCodes.CommandStatus.TimedOut;
                // TIMED_OUT is an unknown execution outcome — do not invent arm/siren changes.
                _commands.AddStatusHistory(new CommandStatusHistory
                {
                    CommandId = command.Id,
                    FromStatus = from,
                    ToStatus = DbStatusCodes.CommandStatus.TimedOut,
                    ReasonCode = ExecuteCommandDraft.HistoryReasons.TimedOut,
                    ChangedAt = now,
                    IsLateAck = false
                });
                marked++;
            }

            if (marked > 0)
                await _uow.SaveChangesAsync(ct);

            await tx.CommitAsync(ct);
            return marked;
        }
        catch
        {
            await tx.RollbackAsync(ct);
            throw;
        }
    }

    private async Task<bool> ProcessEventPersistedAsync(
        OutboxMessage candidate,
        MqttOutboxOptions opts,
        CancellationToken ct)
    {
        var outbox = await _commands.GetOutboxForUpdateAsync(candidate.Id, ct);
        if (outbox is null || outbox.ProcessedAt is not null)
            return false;

        var now = DateTimeOffset.UtcNow;
        outbox.AttemptCount += 1;

        if (!string.Equals(outbox.AggregateType, EventPersistedDraft.OutboxAggregateType, StringComparison.Ordinal))
        {
            outbox.LastErrorCode = EventPersistedDraft.RejectCodes.AggregateMissing;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                outbox.ProcessedAt = now;
            return true;
        }

        var alarm = await _alarms.GetByIdAsync(outbox.AggregateId, ct);
        if (alarm is null || !TryGetEventPersistedRouting(outbox.Payload, out var deviceId, out var eventUid)
            || alarm.DeviceId != deviceId
            || alarm.EventUid != eventUid)
        {
            outbox.LastErrorCode = EventPersistedDraft.RejectCodes.AggregateMissing;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                outbox.ProcessedAt = now;
            return true;
        }

        if (!_publisher.IsLivePublishEnabled)
        {
            outbox.LastErrorCode = EventPersistedDraft.RejectCodes.PublishDisabled;
            outbox.AvailableAt = now.AddSeconds(Math.Max(30, opts.RetryDelaySeconds));
            return true;
        }

        try
        {
            var topic = EventPersistedDraft.Topics.Commands(deviceId);
            await _publisher.PublishAsync(topic, EventPersistedPayload.Wire(outbox.Payload), ct);
            // MQTT PUBACK ≠ proof the device dropped its local copy; only marks transport done.
            // One stored row can still owe a second phase. That phase stays unprocessed.
            var remaining = EventPersistedPayload.ReadQueue(outbox.Payload);
            if (remaining.Count > 0)
                remaining.RemoveAt(0);
            if (remaining.Count == 0)
            {
                outbox.ProcessedAt = now;
                outbox.LastErrorCode = null;
            }
            else
            {
                outbox.Payload = EventPersistedPayload.Build(deviceId, eventUid, remaining[0], remaining);
                outbox.ProcessedAt = null;
                outbox.AttemptCount = 0;
                outbox.AvailableAt = now;
                outbox.LastErrorCode = null;
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to publish EVENT_PERSISTED outbox {OutboxId}", outbox.Id);
            outbox.LastErrorCode = EventPersistedDraft.RejectCodes.PublishFailed;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                outbox.AvailableAt = now.AddHours(1);
        }

        return true;
    }

    private static bool TryGetEventPersistedRouting(
        string payloadJson,
        out Guid deviceId,
        out Guid eventUid)
    {
        deviceId = Guid.Empty;
        eventUid = Guid.Empty;
        try
        {
            using var doc = System.Text.Json.JsonDocument.Parse(payloadJson);
            var root = doc.RootElement;
            if (!root.TryGetProperty("deviceId", out var deviceEl)
                || !root.TryGetProperty("eventUid", out var eventEl))
            {
                return false;
            }

            if (deviceEl.ValueKind == System.Text.Json.JsonValueKind.String
                && Guid.TryParse(deviceEl.GetString(), out deviceId)
                && eventEl.ValueKind == System.Text.Json.JsonValueKind.String
                && Guid.TryParse(eventEl.GetString(), out eventUid))
            {
                return true;
            }

            return deviceEl.TryGetGuid(out deviceId) && eventEl.TryGetGuid(out eventUid);
        }
        catch
        {
            return false;
        }
    }

    private async Task<bool> ProcessOwnershipSyncAsync(
        OutboxMessage candidate,
        MqttOutboxOptions opts,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;

        if (!string.Equals(candidate.AggregateType, OwnershipSyncDraft.OutboxAggregateType, StringComparison.Ordinal)
            || !TryGetOwnershipSyncRouting(candidate.Payload, out var deviceId, out var ownershipVersion))
        {
            var invalidOutbox = await _commands.GetOutboxForUpdateAsync(candidate.Id, ct);
            if (invalidOutbox is null || invalidOutbox.ProcessedAt is not null)
                return false;

            invalidOutbox.AttemptCount += 1;
            invalidOutbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.AggregateMissing;
            invalidOutbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (invalidOutbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                invalidOutbox.ProcessedAt = now;
            return true;
        }

        // Canonical lock order: devices -> outbox_messages (matches TransferAsync/LinkInitialAsync/UnlinkAsync).
        var device = await _devices.GetByIdForUpdateAsync(deviceId, ct);
        var outbox = await _commands.GetOutboxForUpdateAsync(candidate.Id, ct);
        if (outbox is null || outbox.ProcessedAt is not null)
            return false;

        outbox.AttemptCount += 1;

        if (device is null)
        {
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.AggregateMissing;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                outbox.ProcessedAt = now;
            return true;
        }

        if (ownershipVersion < device.CurrentOwnershipVersion)
        {
            // Superseded by a newer link/transfer/unlink; do not publish stale ownership state.
            outbox.ProcessedAt = now;
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.OwnershipTransferred;
            return true;
        }

        if (!_publisher.IsLivePublishEnabled)
        {
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.PublishDisabled;
            outbox.AvailableAt = now.AddSeconds(Math.Max(30, opts.RetryDelaySeconds));
            return true;
        }

        try
        {
            var topic = ExecuteCommandDraft.Topics.Commands(deviceId);
            await _publisher.PublishAsync(topic, outbox.Payload, ct);
            outbox.ProcessedAt = now;
            outbox.LastErrorCode = null;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to publish OWNERSHIP_SYNC outbox {OutboxId} for device {DeviceId}", outbox.Id, deviceId);
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.PublishFailed;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                outbox.AvailableAt = now.AddHours(1);
        }

        return true;
    }

    private static bool TryGetOwnershipSyncRouting(
        string payloadJson,
        out Guid deviceId,
        out long ownershipVersion)
    {
        deviceId = Guid.Empty;
        ownershipVersion = -1;
        try
        {
            using var doc = System.Text.Json.JsonDocument.Parse(payloadJson);
            var root = doc.RootElement;
            if (!root.TryGetProperty("deviceId", out var deviceEl)
                || !root.TryGetProperty("ownershipVersion", out var versionEl))
            {
                return false;
            }

            var hasDevice = deviceEl.ValueKind == System.Text.Json.JsonValueKind.String
                ? Guid.TryParse(deviceEl.GetString(), out deviceId)
                : deviceEl.TryGetGuid(out deviceId);

            return hasDevice && versionEl.TryGetInt64(out ownershipVersion) && ownershipVersion >= 0;
        }
        catch
        {
            return false;
        }
    }

    private async Task<bool> ProcessOneAsync(
        OutboxMessage candidate,
        MqttOutboxOptions opts,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;

        // Peek device id without locking outbox first so we acquire
        // devices -> device_states -> device_ownerships -> device_commands -> outbox_messages
        // in the same canonical order as transfer/unlink/command-create (eliminates 40P01 deadlocks).
        var peeked = await _commands.GetByIdAsync(candidate.AggregateId, ct);
        _uow.ClearChangeTracker();

        if (peeked is null)
        {
            var missingOutbox = await _commands.GetOutboxForUpdateAsync(candidate.Id, ct);
            if (missingOutbox is null || missingOutbox.ProcessedAt is not null)
                return false;

            missingOutbox.AttemptCount += 1;
            missingOutbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.AggregateMissing;
            missingOutbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (missingOutbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                missingOutbox.ProcessedAt = now; // park — do not publish a missing aggregate forever
            return true;
        }

        var deviceId = peeked.DeviceId;
        _ = await _devices.GetByIdForUpdateAsync(deviceId, ct);
        var state = await _devices.GetStateForUpdateAsync(deviceId, ct);
        var openOwnership = await _devices.GetOpenOwnershipForUpdateAsync(deviceId, ct);
        var command = await _commands.GetByIdForUpdateAsync(candidate.AggregateId, ct);
        var outbox = await _commands.GetOutboxForUpdateAsync(candidate.Id, ct);
        if (outbox is null || outbox.ProcessedAt is not null)
            return false;

        outbox.AttemptCount += 1;

        if (command is null)
        {
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.AggregateMissing;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
                outbox.ProcessedAt = now;
            return true;
        }

        using var _logScope = ObservabilityLogScopes.BeginOutboxCommand(
            _logger, deviceId, command.IdempotencyKey, command.Id, outbox.Id);

        if (command.Status is DbStatusCodes.CommandStatus.Cancelled
            or DbStatusCodes.CommandStatus.Executed
            or DbStatusCodes.CommandStatus.Rejected)
        {
            // Terminal without needing publish (or already closed); mark outbox done.
            outbox.ProcessedAt = now;
            outbox.LastErrorCode = null;
            return true;
        }

        if (now >= command.ExpiresAt)
        {
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.CommandExpired;
            outbox.ProcessedAt = now;
            return true;
        }

        // Refuse publish for a prior ownership period after transfer/unlink.
        // Held under device+state+ownership+command FOR UPDATE until this transaction commits,
        // so transfer cannot Commit an ownership change underneath an in-flight publish decision.
        if (openOwnership is null
            || openOwnership.Id != command.OwnershipId
            || openOwnership.Version != command.OwnershipVersion
            || openOwnership.Status != DbStatusCodes.Ownership.Active)
        {
            CancelCommandForEndedOwnership(command, now);
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.OwnershipTransferred;
            outbox.ProcessedAt = now;
            return true;
        }

        if (state is null || state.ConfirmedOwnershipVersion < command.OwnershipVersion)
        {
            // Hold publish until ownership is device-confirmed (transfer / initial sync).
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.OwnershipVersionStale;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            return true;
        }

        if (!_publisher.IsLivePublishEnabled)
        {
            // G1/ops gate: durable row stays pending for a future live publisher.
            // Tests replace IMqttOutboundPublisher with a recording enabled publisher.
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.PublishDisabled;
            outbox.AvailableAt = now.AddSeconds(Math.Max(30, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
            {
                _logger.LogWarning(
                    "Outbox command {CommandId} parked because live MQTT publish is disabled (G1/ops).",
                    command.Id);
            }

            return true;
        }

        try
        {
            var topic = ExecuteCommandDraft.Topics.Commands(command.DeviceId);
            // Publish while still holding device/state/ownership/command locks inside the ambient TX.
            await _publisher.PublishAsync(topic, outbox.Payload, ct);

            // Ownership cannot have been ended underneath us: transfer waits on the same locks.
            // Re-read tracked open ownership is unnecessary; locks are held until Commit.
            // PUBACK / transport success is NOT device execution — only marks sent for ACK wait.
            // Backend cannot retract a message already handed to the publisher/broker (G1/ESP concern).
            if (command.SentAt is null)
                command.SentAt = now;

            outbox.ProcessedAt = now;
            outbox.LastErrorCode = null;

            _commands.AddStatusHistory(new CommandStatusHistory
            {
                CommandId = command.Id,
                FromStatus = command.Status,
                ToStatus = command.Status,
                ReasonCode = ExecuteCommandDraft.HistoryReasons.Published,
                ChangedAt = now,
                IsLateAck = false
            });
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to publish outbox {OutboxId} for command {CommandId}", outbox.Id, command.Id);
            outbox.LastErrorCode = ExecuteCommandDraft.RejectCodes.PublishFailed;
            outbox.AvailableAt = now.AddSeconds(Math.Max(1, opts.RetryDelaySeconds));
            if (outbox.AttemptCount >= Math.Max(1, opts.MaxAttempts))
            {
                // Keep row unprocessed so ops can inspect; stop tight retry loop via far AvailableAt.
                outbox.AvailableAt = now.AddHours(1);
            }
        }

        return true;
    }

    private void CancelCommandForEndedOwnership(
        Domain.Entities.Commands.DeviceCommand command,
        DateTimeOffset now)
    {
        if (command.Status is not (DbStatusCodes.CommandStatus.Pending or DbStatusCodes.CommandStatus.TimedOut))
            return;

        var from = command.Status;
        command.Status = DbStatusCodes.CommandStatus.Cancelled;
        command.RejectCode = ExecuteCommandDraft.RejectCodes.OwnershipTransferred;
        if (from == DbStatusCodes.CommandStatus.TimedOut && command.ReconciledAt is null)
            command.ReconciledAt = now;

        _commands.AddStatusHistory(new CommandStatusHistory
        {
            CommandId = command.Id,
            FromStatus = from,
            ToStatus = DbStatusCodes.CommandStatus.Cancelled,
            ReasonCode = ExecuteCommandDraft.HistoryReasons.OwnershipTransferred,
            ChangedAt = now,
            IsLateAck = false
        });
    }
}
