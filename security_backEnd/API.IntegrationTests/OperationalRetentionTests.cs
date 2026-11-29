using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using API.IntegrationTests.Support;
using Application.Interfaces.Services;
using Domain.Constants;
using Domain.Entities.Commands;
using Domain.Entities.Events;
using Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace API.IntegrationTests;

[Collection(nameof(AuthHttpCollection))]
public sealed class OperationalRetentionTests : IAsyncLifetime
{
    private readonly AuthApiFactory _factory = new(settings: new Dictionary<string, string?>
    {
        ["OperationalRetention:Enabled"] = "false",
        ["OperationalRetention:OperationalRetentionDays"] = "30"
    });
    private HttpClient _client = null!;

    public async Task InitializeAsync()
    {
        await _factory.InitializeDatabaseAsync();
        _client = _factory.CreateJsonClient();
    }

    public async Task DisposeAsync()
    {
        _client.Dispose();
        await _factory.DisposeAsync();
    }

    [Fact]
    public async Task Purge_Removes_Stale_Operational_Rows_But_Keeps_Device_Ownership()
    {
        using var adminClient = await CreateAuthorizedClientAsync(AuthApiFactory.AdminUserName);
        var deviceId = await RegisterActivateAsync(adminClient, "hw-retention-01", "احتفاظ");

        Guid ownershipId;
        long ownershipVersion;
        await using (var scope = _factory.Services.CreateAsyncScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var ownership = await db.DeviceOwnerships
                .Where(o => o.DeviceId == deviceId && o.Status == DbStatusCodes.Ownership.Active)
                .SingleAsync();
            ownershipId = ownership.Id;
            ownershipVersion = ownership.Version;
        }

        var oldCommandId = Guid.NewGuid();
        var oldAlarmId = Guid.NewGuid();
        var eventUid = Guid.NewGuid();
        var oldOccurred = DateTimeOffset.UtcNow.AddDays(-60);

        await using (var scope = _factory.Services.CreateAsyncScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            db.AlarmEvents.Add(new AlarmEvent
            {
                Id = oldAlarmId,
                DeviceId = deviceId,
                EventUid = eventUid,
                OwnershipId = ownershipId,
                OwnershipVersion = ownershipVersion,
                SensorKeySnapshot = "vibration-1",
                Status = AlarmEventDraft.AlarmPhase.Ended,
                ReceivedAt = oldOccurred,
                EndedReceivedAt = oldOccurred.AddMinutes(1),
                ClockTrusted = true
            });
            db.DeviceCommands.Add(new DeviceCommand
            {
                Id = oldCommandId,
                DeviceId = deviceId,
                OwnershipId = ownershipId,
                OwnershipVersion = ownershipVersion,
                RequestedByUserId = AuthApiFactory.OwnerId,
                CommandSequence = 99,
                CommandType = DbStatusCodes.CommandType.Arm,
                Status = DbStatusCodes.CommandStatus.Executed,
                CreatedAt = oldOccurred,
                ExpiresAt = oldOccurred.AddMinutes(5),
                IdempotencyKey = Guid.NewGuid(),
                ObservedStateSequence = 1
            });
            await db.SaveChangesAsync();
        }

        await using (var scope = _factory.Services.CreateAsyncScope())
        {
            var retention = scope.ServiceProvider.GetRequiredService<IOperationalRetentionService>();
            var result = await retention.PurgeEligibleOperationalRowsAsync();
            Assert.True(result.CommandsRemoved >= 1);
            Assert.True(result.AlarmEventsRemoved >= 1);
        }

        await using (var scope = _factory.Services.CreateAsyncScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            Assert.False(await db.DeviceCommands.AnyAsync(c => c.Id == oldCommandId));
            Assert.False(await db.AlarmEvents.AnyAsync(a => a.Id == oldAlarmId));
            Assert.True(await db.DeviceOwnerships.AnyAsync(o => o.Id == ownershipId));
            Assert.True(await db.Devices.AnyAsync(d => d.Id == deviceId));
        }
    }

    private async Task<Guid> RegisterActivateAsync(HttpClient adminClient, string hardwareUid, string displayName)
    {
        var response = await adminClient.PostAsJsonAsync("/api/admin/devices", new
        {
            hardwareUid,
            displayName,
            credential = new { authType = DbStatusCodes.AuthType.PasswordHash, password = "MqttSecret!99" },
            settings = new { eventBufferCapacity = 64, commandTtlSeconds = 120, alarmRule = new { schemaVersion = 1 } }
        });
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var deviceId = (await AuthApiFactory.ReadDataAsync(response)).GetProperty("id").GetGuid();

        var link = await adminClient.PostAsJsonAsync($"/api/admin/devices/{deviceId}/link", new { ownerUserId = AuthApiFactory.OwnerId });
        Assert.Equal(HttpStatusCode.Created, link.StatusCode);
        var ownershipVersion = (await AuthApiFactory.ReadDataAsync(link)).GetProperty("ownershipVersion").GetInt64();

        await using var scope = _factory.Services.CreateAsyncScope();
        var ownerships = scope.ServiceProvider.GetRequiredService<IDeviceOwnershipService>();
        Assert.True((await ownerships.ConfirmOwnershipVersionAsync(deviceId, ownershipVersion)).Activated);
        return deviceId;
    }

    private async Task<HttpClient> CreateAuthorizedClientAsync(string userName)
    {
        var login = await _client.PostAsJsonAsync("/api/auth/login", new
        {
            userName,
            password = AuthApiFactory.Password,
            refreshDelivery = "body"
        });
        Assert.Equal(HttpStatusCode.OK, login.StatusCode);
        var access = (await AuthApiFactory.ReadDataAsync(login)).GetProperty("accessToken").GetString()!;
        var client = _factory.CreateJsonClient();
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", access);
        return client;
    }
}