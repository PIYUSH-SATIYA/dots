#!/usr/bin/env bash
# One-shot idle baseline for the Hyprland + Quickshell desktop.
# Run after a fresh login, with no Chromium/editor/agent windows open.
#
# Tracked at ~/.config/tools/capture-baseline.sh; run it through the
# ~/.local/bin/capture-baseline symlink (see docs/audit/04-git-tracking.md).
# Usage: capture-baseline [output.md]
set -euo pipefail

OUT="${1:-${XDG_CACHE_HOME:-$HOME/.cache}/baseline-$(date +%Y%m%d-%H%M%S).md}"
mkdir -p "$(dirname "$OUT")"

# label|pgrep args
COMPONENTS=(
  "Hyprland|-x Hyprland"
  "quickshell|-x quickshell"
  "awww-daemon|-x awww-daemon"
  "xdg-desktop-portal-hyprland|-f /usr/lib/xdg-desktop-portal-hyprland"
  "xdg-desktop-portal-gtk|-f /usr/lib/xdg-desktop-portal-gtk"
  "wireplumber|-x wireplumber"
  "pipewire|-x pipewire"
  "pipewire-pulse|-x pipewire-pulse"
)

labels=()
pids=()
for entry in "${COMPONENTS[@]}"; do
  label=${entry%%|*}
  args=${entry#*|}
  # shellcheck disable=SC2086
  pid=$(pgrep $args 2>/dev/null | head -1 || true)
  if [ -n "$pid" ]; then
    labels+=("$label")
    pids+=("$pid")
  fi
done

declare -A t0
for i in "${!pids[@]}"; do
  t0[$i]=$(awk '{print $14+$15}' "/proc/${pids[$i]}/stat" 2>/dev/null || echo 0)
done
sleep 5
hz=$(getconf CLK_TCK)

KERNEL=$(uname -r)
HYPRVER=$(hyprctl version 2>/dev/null | head -1 || echo unknown)
UPTIME=$(uptime -p)
LOAD=$(cut -d' ' -f1-3 /proc/loadavg)
AC=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo unknown)
PROFILE=$(powerprofilesctl get 2>/dev/null || echo unknown)
MONITOR=$(hyprctl monitors -j 2>/dev/null | python3 -c '
import json, sys
m = json.load(sys.stdin)[0]
print("%s %sx%s@%.2fHz" % (m["name"], m["width"], m["height"], m["refreshRate"]))
' 2>/dev/null || echo unknown)
EGL=$(EGL_PLATFORM=wayland eglinfo 2>/dev/null | awk '/^Wayland platform:/{f=1} f&&/OpenGL core profile renderer/{print; exit}' || true)
GLX=$(glxinfo -B 2>/dev/null | grep -E 'OpenGL renderer string' || true)
TOTALPSS=$(smem -t -c pss -k 2>/dev/null | tail -1 | tr -d ' ' || true)

{
  echo "# Idle baseline — $(date -Is)"
  echo
  echo "## Conditions"
  echo
  echo "- Kernel: \`$KERNEL\`"
  echo "- Hyprland: \`$HYPRVER\`"
  echo "- Uptime: $UPTIME"
  echo "- Load: \`$LOAD\`"
  echo "- AC online: \`$AC\`"
  echo "- Power profile: \`$PROFILE\`"
  echo "- Monitor: \`$MONITOR\`"
  echo
  echo "## Renderers"
  echo
  echo '```'
  { [ -n "$EGL" ] && echo "Wayland EGL: $EGL"; } || true
  { [ -n "$GLX" ] && echo "GLX: $GLX"; } || true
  echo '```'
  echo
  echo "## Processes"
  echo
  echo "| Component | PID | RSS MiB | PSS MiB | USS MiB | CPU % | Threads |"
  echo "| --- | ---: | ---: | ---: | ---: | ---: | ---: |"
  for i in "${!pids[@]}"; do
    p=${pids[$i]}
    r=$(awk '/^Rss:/{print $2}' "/proc/$p/smaps_rollup" 2>/dev/null || echo 0)
    pss=$(awk '/^Pss:/{print $2}' "/proc/$p/smaps_rollup" 2>/dev/null || echo 0)
    u=$(awk '/^Private_Clean:|^Private_Dirty:/{s+=$2} END{print s+0}' "/proc/$p/smaps_rollup" 2>/dev/null || echo 0)
    t1=$(awk '{print $14+$15}' "/proc/$p/stat" 2>/dev/null || echo 0)
    cpu=$(awk -v a="${t0[$i]}" -v b="$t1" -v hz="$hz" 'BEGIN{printf "%.2f", (b-a)/(hz*5)*100}')
    th=$(awk '/^Threads:/{print $2}' "/proc/$p/status" 2>/dev/null || echo 0)
    awk -v label="${labels[$i]}" -v pid="$p" -v r="$r" -v pss="$pss" -v u="$u" -v cpu="$cpu" -v th="$th" \
      'BEGIN{printf "| %s | %s | %.2f | %.2f | %.2f | %s | %s |\n", label, pid, r/1024, pss/1024, u/1024, cpu, th}'
  done
  echo
  echo "## Totals"
  echo
  echo '```'
  free -h
  echo
  echo "Total PSS (smem): $TOTALPSS"
  echo '```'
  echo
  echo "## Failed user units"
  echo
  echo '```'
  systemctl --user list-units --state=failed --no-pager 2>/dev/null || true
  echo '```'
} > "$OUT"

echo "wrote $OUT"
