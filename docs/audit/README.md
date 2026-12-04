# Config audit — index

Audit date: 2026-12-03/04. Scope: `/home/pbs/.config` on Arch + Hyprland.
Method: evidence first — installed package, running process, active-config
reference, or shell history. "No evidence" is marked REVIEW, not deleted.

## Read in this order

1. [`00-machine-snapshot.md`](00-machine-snapshot.md) — measured baseline and
   method limits.
2. [`01-theme-system.md`](01-theme-system.md) — how theming works, file by file,
   the Python→bash verdict, and its bugs.
3. [`02-config-inventory.md`](02-config-inventory.md) — every config dir:
   used / redundant / dead.
4. [`03-notifications.md`](03-notifications.md) — why the OpenCode plugin is
   redundant and the minimal native setup.
5. [`04-git-tracking.md`](04-git-tracking.md) — what is tracked, what should
   not be, and what a fresh clone still misses.
6. [`05-action-plan.md`](05-action-plan.md) — phased, reversible plan.
7. [`06-shell-session.md`](06-shell-session.md) — shell startup, Hyprland,
   Quickshell, portals, GTK/Qt, OpenCode config map.

## The short version

**Keep:** Hyprland Lua config, Quickshell, kitty, theme-system + wal + themes,
wlogout, qt6ct, GTK config, cliphist, nvim, bash fragments, systemd units.

**Delete (dead packages/dirs):** `walker/`, `elephant/`, `menus/`, `qalculate/`,
`xsettingsd/`, `hypr/hyprpaper.conf`, `xdg-terminal.list`, `go/`, `uv/`,
`yay/`, `mpv/`, `.agents/`, `nvim.log`, `QtProject.conf`, `kdeglobals`,
`wal/override-special.py`, `wal/templates/colors-gtk.css`.

**Remove redundancy:** the OpenCode notifier plugin (native alerts already
exist); the invalid kitty notification duration options; htop/nvtop if unused.

**Fix:** polkit agent path, `playerctl`, `qalc`, `wf-recorder`; duplicated bash
sourcing; theme state on fresh clone; `themes/*/nvim.txt` tracking; OpenCode
agents/skills not being backed up; absolute `/home/pbs` paths.

**Keep Python:** `opencode-theme.py` does OKLCH math and JSON generation; a bash
port would be worse. Add a test and a version guard instead.

## Progress

Done on branch `agent/restore-config` (commit `07f0d71`):

- [x] `github-copilot/` is untracked and ignored. The local credential file is
  untouched.
- [x] `themes/*/nvim.txt` is tracked.
- [x] OpenCode `agents/`, `skills/`, and `cli.json` are tracked. `cli.json` is
  the live config; the stale `tui.json` was removed.
- [x] `~/.bashrc`, `~/.bash_profile`, and `~/.gitconfig` are symlinks into this
  repo. Duplicate shell sourcing and the duplicate `ls` alias are fixed.
- [x] `refresh-rate-switch` is in the repo; the unit uses the repo path and the
  enable symlink is relative.
- [x] Polkit autostart points at `/usr/lib/hyprpolkitagent/hyprpolkitagent`.
- [x] `playerctl` and `libqalculate` (`qalc`) are installed.
- [x] Package manifests are frozen at the 2026-12-05 cutoff: 203 repo packages
  and 14 foreign/AUR packages.
- [ ] `wf-recorder` is intentionally **not** installed; the `ALT+PRINT` bind is
  kept for later.

Remaining work is Phase 2 onward in `05-action-plan.md`.

## Before applying anything

- The committed `github-copilot/auth.db` was an empty shell; the live token is
  local. No token was pushed. It is now untracked.
- The repo is public. Do not add personal secrets.
- Do Phase 1 (restore correctness) before deleting configs.
