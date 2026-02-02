using System;
using System.IO;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

namespace GetUp.Desktop.Services;

public sealed class SettingsStore
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
    };

    private readonly SemaphoreSlim _gate = new(1, 1);

    public GetUpSettings Current { get; private set; } = new();

    public event EventHandler? Changed;

    public async Task LoadAsync(CancellationToken cancellationToken = default)
    {
        await _gate.WaitAsync(cancellationToken);
        try
        {
            var settingsPath = GetSettingsPath();
            if (!File.Exists(settingsPath))
            {
                Current = new GetUpSettings();
                return;
            }

            var json = await File.ReadAllTextAsync(settingsPath, cancellationToken);
            Current = JsonSerializer.Deserialize<GetUpSettings>(json, JsonOptions) ?? new GetUpSettings();
        }
        finally
        {
            _gate.Release();
        }
    }

    public async Task SaveAsync(CancellationToken cancellationToken = default)
    {
        await _gate.WaitAsync(cancellationToken);
        try
        {
            var settingsPath = GetSettingsPath();
            Directory.CreateDirectory(Path.GetDirectoryName(settingsPath)!);

            var json = JsonSerializer.Serialize(Current, JsonOptions);
            await File.WriteAllTextAsync(settingsPath, json, cancellationToken);
        }
        finally
        {
            _gate.Release();
        }
    }

    public void Update(GetUpSettings newSettings)
    {
        Current = newSettings;
        Changed?.Invoke(this, EventArgs.Empty);
    }

    private static string GetSettingsPath()
    {
        var appData = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
        return Path.Combine(appData, "GetUp", "settings.json");
    }
}
