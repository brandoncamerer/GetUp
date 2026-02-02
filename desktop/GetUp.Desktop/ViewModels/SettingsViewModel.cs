using System;
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using GetUp.Desktop.Services;

namespace GetUp.Desktop.ViewModels;

public partial class SettingsViewModel : ObservableObject
{
    private readonly Action<GetUpSettings> _save;
    private readonly Action _cancel;

    [ObservableProperty]
    private int _reminderMinutes;

    [ObservableProperty]
    private int _snoozeMinutes;

    [ObservableProperty]
    private bool _startAtLogin;

    [ObservableProperty]
    private bool _startAtLoginSupported;

    public SettingsViewModel(GetUpSettings settings, bool startAtLoginSupported, Action<GetUpSettings> save, Action cancel)
    {
        _save = save;
        _cancel = cancel;

        ReminderMinutes = settings.ReminderMinutes;
        SnoozeMinutes = settings.SnoozeMinutes;
        StartAtLogin = settings.StartAtLogin;
        StartAtLoginSupported = startAtLoginSupported;
    }

    [RelayCommand]
    private void Save()
    {
        var normalizedReminder = Math.Clamp(ReminderMinutes, 1, 240);
        var normalizedSnooze = Math.Clamp(SnoozeMinutes, 1, 240);

        _save(new GetUpSettings
        {
            ReminderMinutes = normalizedReminder,
            SnoozeMinutes = normalizedSnooze,
            StartAtLogin = StartAtLoginSupported && StartAtLogin,
        });
    }

    [RelayCommand]
    private void Cancel() => _cancel();
}
