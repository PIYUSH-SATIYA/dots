#!/usr/bin/env bash
# Bootstrap a fresh Arch Linux + Hyprland install from this repository.
#
# The repository is expected at ~/.config and *is* the live configuration.
# This script installs the frozen package manifests, creates the home-level
# symlinks, enables the user units, and renders the theme.
#
# Not covered by git (restore these separately):
#   - ~/.local/share/fonts, ~/.icons, ~/Pictures/wallpapers
#   - the machine-specific monitor name / AC power path
#
# Usage: ./bootstrap.sh [--dry-run] [--skip-packages] [--skip-theme]
#
# Do not clone into a non-empty ~/.config without checking what is already
# there; keep a backup of any existing shell/git files.

set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
dry_run=0
skip_packages=0
skip_theme=0

usage() {
	cat <<'EOF'
usage: bootstrap.sh [options]

  --dry-run        print the commands instead of running them
  --skip-packages  do not install the package manifests
  --skip-theme     do not run theme-system/apply-theme.sh
  -h, --help       show this help
EOF
}

for arg in "$@"; do
	case "$arg" in
	--dry-run) dry_run=1 ;;
	--skip-packages) skip_packages=1 ;;
	--skip-theme) skip_theme=1 ;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		printf 'unknown option: %s\n' "$arg" >&2
		usage >&2
		exit 2
		;;
	esac
done

say() { printf '==> %s\n' "$*"; }

run() {
	if ((dry_run)); then
		printf '+'
		printf ' %q' "$@"
		printf '\n'
	else
		"$@"
	fi
}

link() {
	local src="$1" dst="$2"
	if [[ -e "$dst" && ! -L "$dst" ]]; then
		local backup="${dst}.pre-dots.$(date +%Y%m%d%H%M%S)"
		say "Backing up $dst -> $backup"
		run mv "$dst" "$backup"
	fi
	run ln -sfn "$src" "$dst"
}

if [[ "$repo" != "$(realpath -m -- "$config_home")" ]]; then
	cat >&2 <<EOF
error: bootstrap.sh must live inside $config_home
       found: $repo

Clone the repository at $config_home, or move it there, then re-run.
EOF
	exit 1
fi

command -v pacman >/dev/null 2>&1 || {
	printf 'error: pacman not found (this bootstrap targets Arch Linux)\n' >&2
	exit 1
}

for list in packages/pacman-explicit.txt packages/aur-foreign.txt; do
	[[ -f "$repo/$list" ]] || {
		printf 'error: missing %s\n' "$repo/$list" >&2
		exit 1
	}
done

if ((!skip_packages)); then
	say "Installing explicit repository packages"
	run sudo pacman -S --needed - <"$repo/packages/pacman-explicit.txt"

	if [[ -s "$repo/packages/aur-foreign.txt" ]]; then
		aur=""
		for candidate in yay paru; do
			if command -v "$candidate" >/dev/null 2>&1; then
				aur="$candidate"
				break
			fi
		done

		if [[ -n "$aur" ]]; then
			say "Installing foreign/AUR packages with $aur"
			run "$aur" -S --needed - <"$repo/packages/aur-foreign.txt"
		else
			say "No yay/paru found; install packages/aur-foreign.txt manually"
		fi
	fi
else
	say "Skipping package installation (--skip-packages)"
fi

say "Linking home-level files"
run mkdir -p "$HOME/.local/bin"
link "$repo/bash/bashrc" "$HOME/.bashrc"
link "$repo/bash/bash_profile" "$HOME/.bash_profile"
link "$repo/git/config" "$HOME/.gitconfig"
link "$repo/tools/capture-baseline.sh" "$HOME/.local/bin/capture-baseline"
link "$repo/systemd/user/refresh-rate-switch.sh" "$HOME/.local/bin/refresh-rate-switch"
link "$repo/packages/pkg" "$HOME/.local/bin/pkg"

if command -v systemctl >/dev/null 2>&1; then
	say "Enabling user units"
	run systemctl --user daemon-reload
	run systemctl --user enable refresh-rate-switch.service

	# The unit calls hyprctl, so start it here only if Hyprland is already
	# running; otherwise it starts with hyprland-session.target at login.
	if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
		run systemctl --user restart refresh-rate-switch.service
	fi
fi

if ((!skip_theme)); then
	say "Rendering the theme"
	run "$repo/theme-system/apply-theme.sh"
else
	say "Skipping theme render (--skip-theme)"
fi

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
	say "Reloading Hyprland"
	run hyprctl reload

	if command -v qs >/dev/null 2>&1; then
		say "Restarting Quickshell"
		run "$repo/hypr/scripts/shell-mode.sh" restart
	fi
else
	say "Not inside a running Hyprland session; log out and back in to start the shell"
fi

say "Done"
cat <<EOF

Manual steps this repository cannot perform:
  - Fonts:      restore ~/.local/share/fonts, then run: fc-cache -f
  - Icons:      restore ~/.icons
  - Wallpapers: restore ~/Pictures/wallpapers
  - Hardware:   check the monitor name in hypr/monitors.lua (eDP-1) and the
                AC path in systemd/user/refresh-rate-switch.sh
                (/sys/class/power_supply/ACAD/online)
  - Theme:      $repo/theme-system/apply-theme.sh (already run unless --skip-theme)

Then log out and back in.
EOF
