#!/bin/bash

set -euo pipefail

THEME="${1:-}"
STATE="$HOME/.config/theme-system"
THEME_PATH="$HOME/.config/themes/$THEME/$THEME.json"

if [ -z "$THEME" ] || [ ! -f "$THEME_PATH" ]; then
  notify-send "Theme not found" "${THEME:-<empty>}"
  exit 1
fi

printf 'static\n' >"$STATE/mode"
printf '%s\n' "$THEME" >"$STATE/current-theme"

# Not every theme needs a wallpaper directory. When one is missing (or empty)
# still apply the theme's colours instead of aborting under `set -e`.
WALLPAPER_DIR="$HOME/Pictures/wallpapers/$THEME"
FULL_PATH=""
if [ -d "$WALLPAPER_DIR" ]; then
  FULL_PATH=$(
    find "$WALLPAPER_DIR" -type f \
      \( \
      -iname "*.jpg" -o \
      -iname "*.jpeg" -o \
      -iname "*.png" -o \
      -iname "*.webp" \
      \) -print 2>/dev/null | shuf -n 1 || true
  )
fi

if [ -n "$FULL_PATH" ]; then
  "$STATE/set-wallpaper.sh" "$FULL_PATH"
else
  "$STATE/apply-theme.sh"
fi
