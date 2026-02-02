using System;
using Avalonia;
using Avalonia.Controls;
using Avalonia.Controls.ApplicationLifetimes;
using Avalonia.Data.Core;
using Avalonia.Data.Core.Plugins;
using System.Linq;
using Avalonia.Markup.Xaml;
using Avalonia.Platform;
using Avalonia.Threading;
using CommunityToolkit.Mvvm.Input;
using GetUp.Desktop.Services;
using GetUp.Desktop.ViewModels;
using GetUp.Desktop.Views;

namespace GetUp.Desktop;

public partial class App : Application
{
    private readonly SettingsStore _settingsStore = new();
    private ReminderEngine? _engine;
    private TrayIcon? _trayIcon;
    private NativeMenuItem? _remainingItem;
    private AlertWindow? _alertWindow;
    private SettingsWindow? _settingsWindow;

    public override void Initialize()
    {
        AvaloniaXamlLoader.Load(this);
    }

    public override void OnFrameworkInitializationCompleted()
    {
        if (ApplicationLifetime is IClassicDesktopStyleApplicationLifetime desktop)
        {
            // Avoid duplicate validations from both Avalonia and the CommunityToolkit. 
            // More info: https://docs.avaloniaui.net/docs/guides/development-guides/data-validation#manage-validationplugins
            DisableAvaloniaDataAnnotationValidation();

            desktop.ShutdownMode = ShutdownMode.OnExplicitShutdown;

            // Fire-and-forget startup is OK here; we keep the app alive via tray + explicit shutdown.
            _ = StartAsync(desktop);
        }

        base.OnFrameworkInitializationCompleted();
    }

    private async System.Threading.Tasks.Task StartAsync(IClassicDesktopStyleApplicationLifetime desktop)
    {
        await _settingsStore.LoadAsync();

        _engine = new ReminderEngine(
            TimeSpan.FromMinutes(_settingsStore.Current.ReminderMinutes),
            TimeSpan.FromMinutes(_settingsStore.Current.SnoozeMinutes));

        _engine.RemainingChanged += (_, remaining) =>
        {
            Dispatcher.UIThread.Post(() => UpdateRemainingUi(remaining));
        };

        _engine.AlertDue += (_, _) =>
        {
            Dispatcher.UIThread.Post(ShowAlert);
        };

        CreateTray(desktop);
        UpdateRemainingUi(_engine.GetRemaining());

        _engine.Start();
    }

    private void CreateTray(IClassicDesktopStyleApplicationLifetime desktop)
    {
        var menu = new NativeMenu();

        _remainingItem = new NativeMenuItem
        {
            Header = "Next alert: --:--",
            IsEnabled = false,
        };

        menu.Items.Add(_remainingItem);
        menu.Items.Add(new NativeMenuItemSeparator());

        menu.Items.Add(new NativeMenuItem
        {
            Header = "Snooze",
            Command = new RelayCommand(() =>
            {
                _engine?.Snooze();
                _alertWindow?.Close();
                _alertWindow = null;
            }),
        });

        menu.Items.Add(new NativeMenuItem
        {
            Header = "Settings…",
            Command = new RelayCommand(() => ShowSettings(desktop)),
        });

        menu.Items.Add(new NativeMenuItemSeparator());

        menu.Items.Add(new NativeMenuItem
        {
            Header = "Quit",
            Command = new RelayCommand(() =>
            {
                _engine?.Dispose();
                _trayIcon?.Dispose();
                desktop.Shutdown();
            }),
        });

        _trayIcon = new TrayIcon
        {
            ToolTipText = "GetUp",
            Menu = menu,
            IsVisible = true,
        };

        try
        {
            var iconStream = AssetLoader.Open(new Uri("avares://GetUp.Desktop/Assets/avalonia-logo.ico"));
            _trayIcon.Icon = new WindowIcon(iconStream);
        }
        catch
        {
            // If icon loading fails, the tray still works (platform-dependent).
        }
    }

    private void UpdateRemainingUi(TimeSpan remaining)
    {
        if (_remainingItem is null)
        {
            return;
        }

        var mm = (int)Math.Floor(remaining.TotalMinutes);
        var ss = remaining.Seconds;
        _remainingItem.Header = $"Next alert: {mm:00}:{ss:00}";
        if (_trayIcon is not null)
        {
            _trayIcon.ToolTipText = $"GetUp — {mm:00}:{ss:00}";
        }
    }

    private void ShowAlert()
    {
        if (_engine is null)
        {
            return;
        }

        if (_alertWindow is not null)
        {
            _alertWindow.Activate();
            return;
        }

        _alertWindow = new AlertWindow();
        _alertWindow.DataContext = new AlertViewModel(
            snooze: () =>
            {
                _engine.Snooze();
                _alertWindow?.Close();
                _alertWindow = null;
            },
            dismiss: () =>
            {
                _engine.Reset();
                _alertWindow?.Close();
                _alertWindow = null;
            });

        _alertWindow.Closed += (_, _) =>
        {
            _alertWindow = null;
        };

        _alertWindow.Show();
        _alertWindow.Activate();
    }

    private void ShowSettings(IClassicDesktopStyleApplicationLifetime desktop)
    {
        if (_settingsWindow is not null)
        {
            _settingsWindow.Activate();
            return;
        }

        var startAtLoginSupported = StartupRegistration.IsSupported;
        _settingsWindow = new SettingsWindow();
        _settingsWindow.DataContext = new SettingsViewModel(
            settings: _settingsStore.Current,
            startAtLoginSupported: startAtLoginSupported,
            save: newSettings =>
            {
                _settingsStore.Update(newSettings);
                _ = _settingsStore.SaveAsync();

                _engine?.UpdateIntervals(
                    TimeSpan.FromMinutes(newSettings.ReminderMinutes),
                    TimeSpan.FromMinutes(newSettings.SnoozeMinutes));

                if (startAtLoginSupported && OperatingSystem.IsWindows())
                {
                    var exePath = System.Diagnostics.Process.GetCurrentProcess().MainModule?.FileName;
                    if (!string.IsNullOrWhiteSpace(exePath))
                    {
                        StartupRegistration.SetStartAtLogin(newSettings.StartAtLogin, "GetUp", exePath);
                    }
                }

                _settingsWindow?.Close();
                _settingsWindow = null;
            },
            cancel: () =>
            {
                _settingsWindow?.Close();
                _settingsWindow = null;
            });

        _settingsWindow.Closed += (_, _) =>
        {
            _settingsWindow = null;
        };

        // If we ever add a hidden main window, we can set Owner.
        _settingsWindow.Show();
        _settingsWindow.Activate();
    }

    private void DisableAvaloniaDataAnnotationValidation()
    {
        // Get an array of plugins to remove
        var dataValidationPluginsToRemove =
            BindingPlugins.DataValidators.OfType<DataAnnotationsValidationPlugin>().ToArray();

        // remove each entry found
        foreach (var plugin in dataValidationPluginsToRemove)
        {
            BindingPlugins.DataValidators.Remove(plugin);
        }
    }
}