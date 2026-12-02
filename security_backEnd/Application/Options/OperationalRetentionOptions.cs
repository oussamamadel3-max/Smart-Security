namespace Application.Options;

/// <summary>
/// Operational purge of ended alarms, terminal commands, and aged audit rows (BE-T-12 / D-06).
/// Duration: owner-approved 30 days (2026-12-02). Worker remains disabled by default until per-environment enablement.
/// </summary>
public sealed class OperationalRetentionOptions
{
    public const string SectionName = "OperationalRetention";

    /// <summary>When false, the hosted worker idles and only <see cref="IOperationalRetentionService"/> manual calls run in tests.</summary>
    public bool Enabled { get; set; }

    /// <summary>Days to keep operational rows. Owner-approved value: 30 (SRS one-month). Enabling the worker is a separate environment decision.</summary>
    public int OperationalRetentionDays { get; set; } = 30;

    public int PollIntervalHours { get; set; } = 24;
}