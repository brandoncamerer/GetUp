#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASSETS_DIR="$ROOT_DIR/Assets"

SRC_PNG="${1:-}"
if [[ -z "$SRC_PNG" ]]; then
  echo "Usage: $0 /path/to/icon-1024.png" >&2
  exit 2
fi

if [[ ! -f "$SRC_PNG" ]]; then
  echo "Icon PNG not found: $SRC_PNG" >&2
  exit 2
fi

if ! command -v sips >/dev/null 2>&1; then
  echo "Missing 'sips' (expected on macOS)." >&2
  exit 1
fi

if ! command -v iconutil >/dev/null 2>&1; then
  echo "Missing 'iconutil' (expected on macOS)." >&2
  exit 1
fi

mkdir -p "$ASSETS_DIR"

TMPDIR="$(mktemp -d)"
ICONSET_DIR="$TMPDIR/GetUp.iconset"
mkdir -p "$ICONSET_DIR"

make_png() {
  local size="$1"
  local name="$2"
  sips -z "$size" "$size" "$SRC_PNG" --out "$ICONSET_DIR/$name" >/dev/null
}

make_png 16  icon_16x16.png
make_png 32  icon_16x16@2x.png
make_png 32  icon_32x32.png
make_png 64  icon_32x32@2x.png
make_png 128 icon_128x128.png
make_png 256 icon_128x128@2x.png
make_png 256 icon_256x256.png
make_png 512 icon_256x256@2x.png
make_png 512 icon_512x512.png
make_png 1024 icon_512x512@2x.png

OUT_ICNS="$ASSETS_DIR/GetUp.icns"
iconutil -c icns "$ICONSET_DIR" -o "$OUT_ICNS"

rm -rf "$TMPDIR"

echo "Created: $OUT_ICNS"