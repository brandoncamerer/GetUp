namespace GetUp.Desktop.Services;

public sealed class GetUpSettings
{
    public int ReminderMinutes { get; set; } = 30;
    public int SnoozeMinutes { get; set; } = 15;
    public bool StartAtLogin { get; set; } = false;
}
