# GetUp App

A simple macOS menu bar application that reminds you to get up.

## Features
- **Menu Bar Timer:** Shows the time remaining until the next alert right in the menu bar.
- **Status Popover:** Click the icon to see a visual progress bar and controls.
- **Reminders:** "GET UP!" notification.
- **Snooze:** Snooze for a configurable time.
- **Settings:** 
    - Change intervals (Default: 30 mins reminder, 15 mins snooze).
    - **Start at Login:** Toggle to automatically start the app when you log in.

## How to Run
1. Open the `GetUp.app` file in this folder.
2. Allow Notifications when prompted.
3. You will see the timer counting down in your menu bar.

## How to Quit
1. Click the menu bar icon.
2. Click "Quit".

## Building from Source
1. Edit files in `Sources/GetUp/`.
2. Run `./Scripts/bundle_app.sh` to rebuild.

### Package macOS zip
- `./Scripts/package_macos_zip.sh`

Output:
- `dist/GetUp-mac.zip`

### (Recommended) Package macOS DMG (drag to Applications)
- `./Scripts/package_macos_dmg.sh`

Output:
- `dist/GetUp-mac.dmg`

### macOS app icon
1. Create a 1024×1024 PNG (e.g. `icon-1024.png`)
2. Run: `./Scripts/generate_macos_icns.sh /path/to/icon-1024.png`
3. Rebuild/package (zip or dmg)

The icon will be bundled automatically if `Assets/GetUp.icns` exists.

### Generate a default (non-generic) icon
- `python3 Scripts/generate_default_icons.py`
- Then: `./Scripts/generate_macos_icns.sh Assets/icon-1024.png`
- Then re-run `./Scripts/package_macos_dmg.sh` (or zip script)

## Windows Version (Cross‑Platform)
This repo now includes a cross‑platform desktop implementation built with .NET 8 + Avalonia.

- Project: desktop/GetUp.Desktop/
- Requires: .NET SDK 8.x (`dotnet --version`)

### Run (dev)
- `cd desktop/GetUp.Desktop`
- `dotnet run`

### Publish Windows build
- `cd desktop/GetUp.Desktop`
- `dotnet publish -c Release -r win-x64 --self-contained true`

The published output will be under:
- `desktop/GetUp.Desktop/bin/Release/net8.0/win-x64/publish/`

### Package Windows zip
- `./Scripts/package_windows_zip.sh` (defaults to `win-x64`)
- Or: `./Scripts/package_windows_zip.sh win-arm64`

Output:
- `dist/GetUp-desktop-win-x64.zip`
