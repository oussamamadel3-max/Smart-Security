namespace Application.Options;

/// <summary>
/// Operational purge of ended alarms, terminal commands, and aged audit rows (BE-T-12 / D-06 principles).
/// Default disabled; duration follows SRS one-month principle until owner operational sign-off.
/// </summary>
public sealed class OperationalRetentionOptions
{
    public const string SectionName = "OperationalRetention";

    /// <summary>When false, the hosted worker idles and only <see cref="IOperationalRetentionService"/> manual calls run in tests.</summary>
    public bool Enabled { get; set; }

    /// <summary>Days to keep operational rows; SRS default is 30. Not a production lock until D-06 operational validation.</summary>
    public int OperationalRetentionDays { get; set; } = 30;

    public int PollIntervalHours { get; set; } = 24;
}