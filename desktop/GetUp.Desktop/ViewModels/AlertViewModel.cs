using System;
using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;

namespace GetUp.Desktop.ViewModels;

public partial class AlertViewModel : ObservableObject
{
    private readonly Action _snooze;
    private readonly Action _dismiss;

    public AlertViewModel(Action snooze, Action dismiss)
    {
        _snooze = snooze;
        _dismiss = dismiss;
    }

    [RelayCommand]
    private void Snooze() => _snooze();

    [RelayCommand]
    private void Dismiss() => _dismiss();
}
