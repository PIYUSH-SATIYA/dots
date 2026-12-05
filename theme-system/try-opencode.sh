#!/bin/bash
# Pick the pywal accent used by the OpenCode theme, then reload running TUIs.
#
#   ./try-opencode.sh <0-15>   # persist accent, regenerate, reload
#   ./try-opencode.sh reload   # re-read the current theme file
#   ./try-opencode.sh show     # print the current accent and selected token
#
# The choice is stored in theme-system/opencode-accent, so refresh.sh keeps it
# when the wallpaper (and therefore the palette) changes.
set -u

state="$HOME/.config/theme-system"
accent_file="$state/opencode-accent"
generator="$state/opencode-theme.py"
palette="$HOME/.cache/wal/colors.sh"
out="$HOME/.config/opencode/themes/pywal.json"

reload_tuis() {
  local n=0 pid
  for pid in $(pgrep -x opencode 2>/dev/null); do
    if tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null | grep -q 'serve --service'; then
      continue
    fi
    kill -USR2 "$pid" 2>/dev/null && n=$((n + 1))
  done
  printf 'reloaded %d TUI process(es); if it did not change, restart the TUI\n' "$n"
}

read_accent() {
  local idx=4
  if [ -f "$accent_file" ]; then
    IFS= read -r idx <"$accent_file" || true
  fi
  printf '%s' "$idx"
}

palette_colour() {
  grep -E "^color$1=" "$palette" 2>/dev/null | head -n1 | cut -d= -f2 | tr -d "'\""
}

case "${1:-}" in
  reload)
    reload_tuis
    exit 0
    ;;
  show)
    idx=$(read_accent)
    printf 'accent index: %s (%s)\n' "$idx" "$(palette_colour "$idx")"
    python3 - "$out" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
print("selected token:", d["base"]["background"]["action"]["primary"]["$focused"])
PY
    exit 0
    ;;
  '' | *[!0-9]*)
    printf 'usage: %s <0-15> | reload | show\n' "${0##*/}" >&2
    exit 1
    ;;
esac

idx=$1
if [ "$idx" -gt 15 ]; then
  printf 'accent index must be 0-15 (got %s)\n' "$idx" >&2
  exit 1
fi
if [ ! -f "$generator" ]; then
  printf 'missing generator: %s\n' "$generator" >&2
  exit 1
fi

printf '%s\n' "$idx" >"$accent_file"
python3 "$generator" "$palette" "$out" "$idx" || exit 1
printf 'accent %s (%s) -> %s\n' "$idx" "$(palette_colour "$idx")" "$out"
reload_tuis
