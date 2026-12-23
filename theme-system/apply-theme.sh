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
  [ -d "$THEMES" ] || return 1
  for dir in "$THEMES/$DEFAULT_THEME" "$THEMES"/*; do
    candidate=$(basename "$dir")
    if [ -f "$dir/$candidate.json" ]; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

THEME=$(read_state "$STATE/current-theme")
if [ -z "$THEME" ] || [ ! -f "$THEMES/$THEME/$THEME.json" ]; then
  if ! THEME=$(pick_theme); then
    notify-send "Theme system" "No theme found in $THEMES"
    exit 1
  fi
  printf 'theme-system: no valid current-theme; using %s\n' "$THEME" >&2
fi

printf '%s\n' "$THEME" >"$STATE/current-theme"

NVIM_THEME="$THEMES/$THEME/nvim.txt"
if [ -f "$NVIM_THEME" ]; then
  cp "$NVIM_THEME" "$HOME/.config/nvim/lua/current_theme.txt"
else
  printf 'theme-system: %s has no nvim.txt; keeping the existing Neovim colourscheme\n' "$THEME" >&2
fi

"$STATE/refresh.sh"
