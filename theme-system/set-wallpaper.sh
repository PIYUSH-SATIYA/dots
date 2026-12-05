#!/bin/bash

set -euo pipefail

STATE="$HOME/.config/theme-system"
CURRENT_WALLPAPER_FILE="$STATE/current-wallpaper"
WALLPAPER_DIR="$HOME/Pictures/wallpapers"

if ! command -v awww >/dev/null 2>&1; then
  notify-send "Wallpaper" "awww is not installed"
  exit 1
fi

FULL_PATH="${1:-}"
if [ -z "$FULL_PATH" ] && [ -d "$WALLPAPER_DIR" ]; then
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

if [ -z "$FULL_PATH" ] || [ ! -f "$FULL_PATH" ]; then
  notify-send "No wallpaper found"
  exit 1
fi

printf '%s\n' "$FULL_PATH" >"$CURRENT_WALLPAPER_FILE"

TRANSITIONS=(
  "grow"
  "outer"
  "wipe"
  "wave"
  "center"
  "random"
)

TRANSITION=${TRANSITIONS[$RANDOM % ${#TRANSITIONS[@]}]}

awww img "$FULL_PATH" \
  --transition-type "$TRANSITION" \
  --transition-fps 60 \
  --transition-duration 1.2 \
  --transition-step 90

"$STATE/apply-theme.sh"

"$STATE/generate-lockscreen.sh" "$FULL_PATH"
