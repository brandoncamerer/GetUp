#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="GetUp"
RID="${1:-win-x64}"
CONFIG="${CONFIG:-Release}"
SELF_CONTAINED="${SELF_CONTAINED:-true}"

PROJECT_DIR="$ROOT_DIR/desktop/GetUp.Desktop"
PUBLISH_DIR="$PROJECT_DIR/bin/$CONFIG/net8.0/$RID/publish"
OUT_DIR="$ROOT_DIR/dist"
OUT_ZIP="$OUT_DIR/${APP_NAME}-desktop-${RID}.zip"

mkdir -p "$OUT_DIR"

if ! command -v dotnet >/dev/null 2>&1; then
  echo "dotnet not found. Install .NET 8 SDK first." >&2
  exit 1
fi

pushd "$PROJECT_DIR" >/dev/null

dotnet publish -c "$CONFIG" -r "$RID" --self-contained "$SELF_CONTAINED"

popd >/dev/null

if [[ ! -d "$PUBLISH_DIR" ]]; then
  echo "Publish output not found at: $PUBLISH_DIR" >&2
  exit 1
fi

rm -f "$OUT_ZIP"

# Zip contents so the .exe is at the root of the zip.
pushd "$PUBLISH_DIR" >/dev/null
/usr/bin/zip -r "$OUT_ZIP" .
popd >/dev/null

echo "Created: $OUT_ZIP"