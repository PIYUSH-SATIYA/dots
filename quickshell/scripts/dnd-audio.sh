#!/usr/bin/env bash
# Mute or unmute OpenCode's attention-sound stream when Do Not Disturb toggles.
# Usage: dnd-audio.sh on|off
#
# Only the stream whose application.name is "opencode" is touched, so music
# and other apps keep playing. The stream is persistent for the life of the
# OpenCode process, so muting it here covers every attention sound.
set -u

mode=${1:-}
case "$mode" in
  on)  mute=1 ;;
  off) mute=0 ;;
  *)   echo "usage: $0 on|off" >&2; exit 2 ;;
esac

command -v pactl >/dev/null 2>&1 || exit 0

pactl list sink-inputs 2>/dev/null | awk '
  /^Sink Input #/ {
    if (hit) print id
    id=$3; sub("#", "", id); hit=0
  }
  /application\.name = "opencode"/ { hit=1 }
  END { if (hit) print id }
' | while read -r id; do
  [ -n "$id" ] && pactl set-sink-input-mute "$id" "$mute" 2>/dev/null || true
done
