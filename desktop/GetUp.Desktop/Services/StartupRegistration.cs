using System;
using System.Runtime.Versioning;

namespace GetUp.Desktop.Services;

public static class StartupRegistration
{
    public static bool IsSupported => OperatingSystem.IsWindows();

    [SupportedOSPlatform("windows")]
    public static void SetStartAtLogin(bool enabled, string appName, string executablePath)
    {
        if (!OperatingSystem.IsWindows())
        {
            return;
        }

        // Windows: HKCU\Software\Microsoft\Windows\CurrentVersion\Run
        // This will be a no-op on non-Windows.
        using var key = Microsoft.Win32.Registry.CurrentUser.OpenSubKey(
            @"Software\Microsoft\Windows\CurrentVersion\Run",
            writable: true);

        if (key is null)
        {
            return;
        }

        if (enabled)
        {
            key.SetValue(appName, '"' + executablePath + '"');
        }
        else
        {
            key.DeleteValue(appName, throwOnMissingValue: false);
        }
    }
}
