#!/bin/bash

set -euo pipefail

FULL_PATH="${1:-}"
SIZE="${2:-}"
LOCK_WALL="$HOME/.cache/lockscreen.png"
TMP_LOCK="${LOCK_WALL}.tmp.$$.png"

cleanup() {
  rm -f "$TMP_LOCK" 2>/dev/null || true
}
trap cleanup EXIT

if [ -z "$FULL_PATH" ] || [ ! -f "$FULL_PATH" ]; then
  notify-send "Lockscreen" "Wallpaper not found: ${FULL_PATH:-<empty>}"
  exit 1
fi

if ! command -v magick >/dev/null 2>&1; then
  notify-send "Lockscreen" "ImageMagick (magick) is not installed"
  exit 1
fi

# Use the largest connected monitor instead of assuming 1920x1080. An explicit
# second argument still wins, which is useful for testing or odd setups.
if [ -z "$SIZE" ]; then
  SIZE=$(
    hyprctl monitors -j 2>/dev/null | python3 -c '
import json, sys
try:
    monitors = json.load(sys.stdin)
    m = max(monitors, key=lambda x: x.get("width", 0) * x.get("height", 0))
    print("%dx%d" % (m["width"], m["height"]))
except Exception:
    pass
' 2>/dev/null || true
  )
fi
SIZE="${SIZE:-1920x1080}"

mkdir -p "$(dirname "$LOCK_WALL")"
magick "$FULL_PATH" \
  -resize "${SIZE}^" \
  -gravity center \
  -extent "$SIZE" \
  -fill black -colorize 55% \
  "$TMP_LOCK"

mv "$TMP_LOCK" "$LOCK_WALL"
