#!/usr/bin/env bash

set -euo pipefail

action="${1:-toggle}"

if ! pgrep -x quickshell >/dev/null 2>&1; then
	if command -v notify-send >/dev/null 2>&1; then
		notify-send "Quickshell is not running" "Notification control unavailable" >/dev/null 2>&1 || true
	fi
	exit 1
fi

case "$action" in
toggle) qs ipc call notifications toggleCenter ;;
close-latest) qs ipc call notifications closeLatest ;;
clear-all) qs ipc call notifications clearAll ;;
dnd) qs ipc call notifications toggleDnd ;;
*)
	printf 'usage: %s [toggle|close-latest|clear-all|dnd]\n' "$0" >&2
	exit 2
	;;
esac
