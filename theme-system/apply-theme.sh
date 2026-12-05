#!/bin/bash

set -euo pipefail

STATE="$HOME/.config/theme-system"
THEMES="$HOME/.config/themes"
DEFAULT_THEME="osaka-jade"

# The state files are deliberately untracked (they describe this machine, not
# the repo). A fresh clone has none of them, so every read must have a default.
read_state() {
  local value=""
  if [ -f "$1" ]; then
    IFS= read -r value <"$1" || true
  fi
  printf '%s' "$value"
}

pick_theme() {
  local dir candidate
  for dir in "$THEMES/$DEFAULT_THEME" "$THEMES"/*; do
    candidate=$(basename "$dir")
    if [ -f "$dir/$candidate.json" ]; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

MODE=$(read_state "$STATE/mode")
THEME=$(read_state "$STATE/current-theme")
CURRENT_WALLPAPER=$(read_state "$STATE/current-wallpaper")

[ -n "$MODE" ] || MODE="static"

if ! command -v wal >/dev/null 2>&1; then
  notify-send "Theme system" "pywal (wal) is not installed"
  exit 1
fi

# Dynamic mode is only meaningful with a wallpaper that still exists.
if [ "$MODE" = "dynamic" ] && { [ -z "$CURRENT_WALLPAPER" ] || [ ! -f "$CURRENT_WALLPAPER" ]; }; then
  printf 'theme-system: dynamic mode needs an existing wallpaper; falling back to static\n' >&2
  MODE="static"
fi

if [ "$MODE" = "dynamic" ]; then
  printf 'dynamic\n' >"$STATE/mode"
  wal -i "$CURRENT_WALLPAPER" -n --backend colorthief
else
  MODE="static"

  if [ -z "$THEME" ] || [ ! -f "$THEMES/$THEME/$THEME.json" ]; then
    if ! THEME=$(pick_theme); then
      notify-send "Theme system" "No theme found in $THEMES"
      exit 1
    fi
    printf 'theme-system: no valid current-theme; using %s\n' "$THEME" >&2
  fi

  printf 'static\n' >"$STATE/mode"
  printf '%s\n' "$THEME" >"$STATE/current-theme"
  wal -f "$THEMES/$THEME/$THEME.json"

  NVIM_THEME="$THEMES/$THEME/nvim.txt"
  if [ -f "$NVIM_THEME" ]; then
    cp "$NVIM_THEME" "$HOME/.config/nvim/lua/current_theme.txt"
  else
    printf 'theme-system: %s has no nvim.txt; keeping the existing Neovim colourscheme\n' "$THEME" >&2
  fi
fi

"$STATE/refresh.sh"
