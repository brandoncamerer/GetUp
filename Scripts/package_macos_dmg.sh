#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$ROOT_DIR/dist"
APP_NAME="GetUp"
APP_BUNDLE="$ROOT_DIR/$APP_NAME.app"
DMG_PATH="$OUT_DIR/$APP_NAME-mac.dmg"
VOLUME_NAME="$APP_NAME"

mkdir -p "$OUT_DIR"

# Build the .app
"$ROOT_DIR/Scripts/bundle_app.sh"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "Expected app bundle not found at: $APP_BUNDLE" >&2
  exit 1
fi

STAGING_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGING_DIR"' EXIT

cp -R "$APP_BUNDLE" "$STAGING_DIR/$APP_NAME.app"

# Prefer a Finder alias (shows the correct Applications icon in the DMG).
# Fall back to a symlink if osascript/Finder isn't available.
if command -v osascript >/dev/null 2>&1; then
  if ! osascript -e 'tell application "Finder" to make alias file to POSIX file "/Applications" at POSIX file '"\"$STAGING_DIR\"" >/dev/null 2>&1; then
    ln -s /Applications "$STAGING_DIR/Applications"
  fi
else
  ln -s /Applications "$STAGING_DIR/Applications"
fi

rm -f "$DMG_PATH"

hdiutil create -volname "$VOLUME_NAME" -srcfolder "$STAGING_DIR" -ov -format UDZO "$DMG_PATH" >/dev/null

echo "Created: $DMG_PATH"