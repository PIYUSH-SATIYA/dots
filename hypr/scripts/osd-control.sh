#!/usr/bin/env bash

set -euo pipefail

action="${1:-}"
step="${2:-5}"

if ! pgrep -x quickshell >/dev/null 2>&1; then
	if command -v notify-send >/dev/null 2>&1; then
		notify-send "Quickshell is not running" "OSD unavailable" >/dev/null 2>&1 || true
	fi
	exit 1
fi

case "$action" in
volume-up) qs ipc call osd volumeUp "$step" ;;
volume-down) qs ipc call osd volumeDown "$step" ;;
volume-mute) qs ipc call osd toggleMute ;;
brightness-up) qs ipc call osd brightnessUp "$step" ;;
brightness-down) qs ipc call osd brightnessDown "$step" ;;
*)
	printf 'usage: %s [volume-up|volume-down|volume-mute|brightness-up|brightness-down] [step]\n' "$0" >&2
	exit 2
	;;
esac
