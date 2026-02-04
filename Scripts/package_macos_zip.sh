#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="$ROOT_DIR/dist"
APP_PATH="$ROOT_DIR/GetUp.app"
OUT_ZIP="$OUT_DIR/GetUp-mac.zip"

mkdir -p "$OUT_DIR"

# Build the macOS .app bundle (Swift)
"$ROOT_DIR/Scripts/bundle_app.sh"

if [[ ! -d "$APP_PATH" ]]; then
  echo "Expected app bundle not found at: $APP_PATH" >&2
  exit 1
fi

rm -f "$OUT_ZIP"

ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$OUT_ZIP"

echo "Created: $OUT_ZIP"