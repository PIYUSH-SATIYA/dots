#!/usr/bin/env bash

set -euo pipefail

is_running() {
	pgrep -x "$1" >/dev/null 2>&1
}

launch() {
	if command -v setsid >/dev/null 2>&1; then
		setsid -f "$@" >/dev/null 2>&1
	else
		nohup "$@" >/dev/null 2>&1 &
	fi
}

notify() {
	if command -v notify-send >/dev/null 2>&1; then
		notify-send "$@" >/dev/null 2>&1 || true
	fi
}

start_clipboard() {
	if ! pgrep -f 'wl-paste --type text --watch cliphist store' >/dev/null 2>&1; then
		launch wl-paste --type text --watch cliphist store
	fi
	if ! pgrep -f 'wl-paste --type image --watch cliphist store' >/dev/null 2>&1; then
		launch wl-paste --type image --watch cliphist store
	fi
}

stop_quickshell() {
	if ! is_running quickshell; then
		return 0
	fi

	pkill -x quickshell >/dev/null 2>&1 || true
	for _ in {1..20}; do
		is_running quickshell || return 0
		sleep 0.05
	done
}

start_quickshell() {
	if ! command -v quickshell >/dev/null 2>&1; then
		notify "Quickshell is not installed" "Install it to start the desktop shell"
		return 1
	fi

	if is_running quickshell; then
		return 0
	fi

	launch quickshell
	for _ in {1..30}; do
		is_running quickshell && return 0
		sleep 0.1
	done

	notify "Quickshell failed to start" "Check logs with: qs log"
	return 1
}

action="${1:-status}"

case "$action" in
status)
	printf 'quickshell\n'
	;;
start)
	start_clipboard
	start_quickshell
	;;
restart)
	stop_quickshell
	start_clipboard
	start_quickshell
	;;
*)
	printf 'usage: %s [status|start|restart]\n' "$0" >&2
	exit 2
	;;
esac
