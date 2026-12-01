#!/usr/bin/env bash

set -u

mode="${1:-toggle}"

if ! pgrep -x quickshell >/dev/null 2>&1; then
	if command -v notify-send >/dev/null 2>&1; then
		notify-send "Quickshell is not running" "Cannot open the launcher" >/dev/null 2>&1 || true
	fi
	exit 1
fi

if [ "$mode" = "toggle" ]; then
	qs ipc call launcher toggle
else
	qs ipc call launcher toggleMode "$mode"
fi
