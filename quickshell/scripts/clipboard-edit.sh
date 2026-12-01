#!/usr/bin/env bash

set -euo pipefail

identifier="${1:-}"

if [ -z "$identifier" ]; then
	exit 1
fi

tmp="$(mktemp --suffix=.txt)"
trap 'rm -f "$tmp"' EXIT

if ! cliphist decode "$identifier" >"$tmp"; then
	exit 1
fi

before="$(sha256sum "$tmp" | cut -d' ' -f1)"
"${TERMINAL:-kitty}" --class floating_editor -e "${EDITOR:-nvim}" "$tmp"
after="$(sha256sum "$tmp" | cut -d' ' -f1)"

if [ "$before" = "$after" ]; then
	exit 0
fi

printf '%s\n' "$identifier" | cliphist delete
wl-copy <"$tmp"
