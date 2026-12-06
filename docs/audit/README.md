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
4. [`03-notifications.md`](03-notifications.md) — why the OpenCode plugin was
   redundant and the native-only setup (implemented 2026-12-05).
5. [`04-git-tracking.md`](04-git-tracking.md) — what is tracked, what should
   not be, and what a fresh clone still misses.
6. [`05-action-plan.md`](05-action-plan.md) — phased, reversible plan.
7. [`06-shell-session.md`](06-shell-session.md) — shell startup, Hyprland,
   Quickshell, portals, GTK/Qt, OpenCode config map.
8. [`07-performance-baseline.md`](07-performance-baseline.md) — post-cleanup
   idle baseline, renderer proof, and the tracked capture tool.
9. [`08-package-audit.md`](08-package-audit.md) — all 216 explicit packages
   classified with evidence, plus removal sets awaiting approval.

## The short version

**Keep:** Hyprland Lua config, Quickshell, kitty, theme-system + wal + themes,
wlogout, qt6ct, GTK config, cliphist, nvim, bash fragments, systemd units.

**Removed (Phase 2):** `walker/`, `elephant/`, `menus/`, `xsettingsd/`,
`hypr/hyprpaper.conf`, `xdg-terminal.list`, `go/`, `uv/`, `yay/`, `mpv/`,
`.agents/`, `nvim.log`, `QtProject.conf`, `kdeglobals`,
`wal/override-special.py`, `wal/templates/colors-gtk.css`. `qalculate/` was
**kept** because `qalc` is installed and `qalc.cfg` is live.

**Removed (Phase 3):** `nwg-look/` and its package, plus the orphaned
`xcur2png`; `htop/`, `nvtop/`, and `fastfetch/` stay.

**Remove redundancy:** the OpenCode notifier plugin (removed; native alerts
remain); the invalid kitty notification duration options (fixed).

**Fixed (Phases 1–5):** polkit agent path, `playerctl`, `qalc`, duplicated bash
sourcing, theme state on fresh clone, `themes/*/nvim.txt` tracking, OpenCode
agents/skills backup, absolute `/home/pbs` paths, and the theme pipeline.
`wf-recorder` is intentionally **not** installed; the `ALT+PRINT` bind is kept.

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
- [x] Package manifests are frozen at the 2026-12-05 cutoff: **202 repository
  + 14 foreign = 216 explicit packages** (the earlier "203 repo" note was a
  counting error; `yay-debug` is a foreign dependency orphan, not explicit).
  After the 2026-12-06 removal of `protobuf` and `bear`, the live manifests are
  **200 repo + 14 foreign = 214**.
- [ ] `wf-recorder` is intentionally **not** installed; the `ALT+PRINT` bind is
  kept for later.

Done on branch `agent/notification-cleanup` (2026-12-05):

- [x] Removed the `@mohak34/opencode-notifier` plugin, its config/state, and the
  six custom WAVs. Native OpenCode attention is the only agent alert path.
- [x] Fixed kitty: `notify_on_cmd_finish unfocused 10 notify`; consolidated
  duplicate `shell_integration` / `enable_audio_bell` lines; corrected
  `cursor_unfocused` → `cursor_shape_unfocused`.
- [x] DND now hides banners and mutes OpenCode's PipeWire stream via
  `quickshell/scripts/dnd-audio.sh`; other apps are unaffected.

Done on branch `agent/dead-config-cleanup` (2026-12-05):

- [x] Deleted the verified-dead tracked configs (`walker/`, `elephant/`,
  `xsettingsd/`, `hypr/hyprpaper.conf`, `go/`, `uv/`, `QtProject.conf`,
  `wal/override-special.py`, `wal/templates/colors-gtk.css`).
- [x] Removed empty untracked dirs (`menus/`, `yay/`, `mpv/`, `.agents/`).
- [x] Moved untracked `nvim.log` and `kdeglobals` to
  `/tmp/opencode/config-restore-backup/` instead of deleting them.
- [x] Kept `qalculate/qalc.cfg`: `qalc` is installed, so the original
  "qalc missing" verdict was stale.

Done on branch `agent/theme-hardening` (2026-12-05):

- [x] `apply-theme.sh` reads missing state with defaults, falls back to the
  `osaka-jade` if present, otherwise the first available theme, and warns when a theme has no `nvim.txt`.
- [x] `set-theme.sh` no longer aborts when a theme has no wallpaper directory.
- [x] GTK imports and hyprlock paths are relative/`$HOME`; wlogout imports the
  generated GTK palette instead of an absolute pywal-cache path.
- [x] `refresh.sh` only toggles the GTK theme and restarts the portal when
  `colors-gtk.css` actually changed.
- [x] `opencode-theme.py` has a golden-output self-test; `render.sh` warns when
  the installed OpenCode version differs from the tested `2.4.3`.
- [x] `generate-lockscreen.sh` uses the largest monitor instead of `1920x1080`.
- [x] Removed the two unused keys from `themes/solitude/solitude.json`.

Done on branch `agent/opencode-theme-simple` (2026-12-05):

- [x] `opencode-theme.py` keeps the exact system-theme derivation and overrides
  only `background.action.primary.$focused` (and its label) with a raw pywal
  accent. Output for accent 4 is byte-identical to the previous generator.
- [x] The accent slot is persisted in `theme-system/opencode-accent`
  (gitignored), so a wallpaper change keeps it.
- [x] `try-opencode.sh <0-15> | show | reload` changes the accent and reloads
  TUIs; `render.sh` reads the same state.

Done on branch `agent/package-audit` (2026-12-05):

- [x] Reconciled the manifests: 202 repo + 14 foreign = 216 explicit; no
  repo→foreign drift.
- [x] Classified all 216 explicit packages with reverse-dependency, size,
  binary, config-reference, history, process, desktop-entry, and app-data
  evidence.
- [x] Wrote [`08-package-audit.md`](08-package-audit.md): 152 keep, 15 review,
  49 remove candidates (97 MiB explicit, 324 MiB recursive). No package was
  removed.
- [x] Recorded the 2026-12-05 decisions: remove 30 packages (621 MiB
  recursive), keep X11, Packet Tracer removed (data backed up), and keep
  `libva-intel-driver` and `meson`. On 2026-12-06 you removed `protobuf` and
  `bear`; the manifests were refreshed to 200 repo + 14 foreign. The approved
  `pacman -Rns` set still awaits a sudo run.

Remaining work is the optional Phase 6 follow-ups in `05-action-plan.md`; the
approved package removals await a sudo run.

## Before applying anything

- The committed `github-copilot/auth.db` was an empty shell; the live token is
  local. No token was pushed. It is now untracked.
- The repo is public. Do not add personal secrets.
- Do Phase 1 (restore correctness) before deleting configs.
