# 05 — Action plan

Status: **Phases 1–5 are done, and Phase 6 items 1–4 are done.** Phase 1
on `agent/restore-config` and `agent/package-manifests`; notification cleanup on
`agent/notification-cleanup`; dead-config deletion on
`agent/dead-config-cleanup`; theme hardening on `agent/theme-hardening`;
final accent wiring on `agent/opencode-theme-simple`; performance work on
`agent/phase6-performance`. Tracked: theme→Neovim mappings,
OpenCode agents/skills/`cli.json`, shell and Git symlinks, the refresh-rate
script, and the baseline capture tool. Fixed: polkit path, `playerctl`, `qalc`,
notifications, the kitty options, the theme pipeline, the forced
software-rendering flag, and the refresh-rate startup race. Phase 3 removed
`nwg-look`; `htop`, `nvtop`, and `fastfetch` stay. Package manifests are
updated at the 2026-12-05 cutoff. The package audit is documented in
[`08-package-audit.md`](08-package-audit.md); the approved removals await a
sudo run.

Work top-down; each phase is independently verifiable and reversible. The goal
is not "delete the most files", it is "know what runs, remove what does not, and
make a fresh clone behave like this machine".

## Phase 0 — Correct the record and protect credentials

1. **No token leak.** The committed `github-copilot/auth.db` is an empty 4 KB
   SQLite shell. The live token is local and was checkpointed into the working
   file by this audit's read query. Do not commit the working file.
2. **Chromium OAuth secret.** `chromium-flags.conf` contains the stock
   Chromium/Chrome OAuth client secret (shared, not personal). If you generated
   it yourself, rotate it; otherwise it is not a personal leak.
3. **Keep `opencode/service.json` ignored.** It contains a password.
4. **Decision:** do you want `auth.db` untracked and ignored, or removed from
   history? History purge is unnecessary for a token that was never pushed, but
   it is still a credential store in a public repo.

## Phase 1 — Make the repo actually restore the machine

Do this before deleting anything.

| Task | Why | Files |
| --- | --- | --- |
| Track `themes/*/nvim.txt` | theme→Neovim mapping is lost on clone | remove `.gitignore:73` |
| Track OpenCode agents/skills/config | 3 agents + 18 skills are currently ignored | allowlist `opencode/agents/`, `opencode/skills/`, `cli.json`, `tui.json` |
| Add `home/` overlay | `~/.bashrc`, `~/.bash_profile`, `~/.gitconfig` are outside the repo | `home/.bashrc`, `home/.bash_profile`, `home/.gitconfig`, `home/.local/bin/refresh-rate-switch` |
| ~~Add package manifests~~ **done** | 202 repo + 14 foreign frozen at 2026-12-05 | `packages/pacman-explicit.txt`, `packages/aur-foreign.txt` |
| Add `bootstrap.sh` | copy/symlink config, seed theme state, enable units | new file |
| Stop tracking the enablement symlink | it points at `/home/pbs/...` | `git rm --cached systemd/user/default.target.wants/refresh-rate-switch.service`; enable in bootstrap |
| Seed theme state | `apply-theme.sh` fails without `mode`/`current-wallpaper` | bootstrap writes `static`, `osaka-jade`, a wallpaper |
| Untrack generated files | they are rebuildable or machine-local | `go/telemetry/mode`, `uv/uv-receipt.json`, `nvim/temp-opencode-install.txt`, `htop/htoprc`, `github-copilot/*` |

**Exit test:** clone into a temp dir, run `bootstrap.sh` in a container/VM or a
second user, and confirm Hyprland, Quickshell, kitty, nvim, and the theme come
up without manual edits.

## Phase 2 — Delete definite dead configs

**Done 2026-12-05** on `agent/dead-config-cleanup`. Removed (tracked, so
git-reversible): `walker/`, `elephant/`, `menus/`, `xsettingsd/`,
`hypr/hyprpaper.conf`, `xdg-terminal.list`, `go/`, `uv/uv-receipt.json`,
`QtProject.conf`, `wal/override-special.py`, and
`wal/templates/colors-gtk.css`. Removed empty untracked dirs `yay/`, `mpv/`, and
`.agents/`. Moved `nvim.log` and `kdeglobals` to
`/tmp/opencode/config-restore-backup/` instead of deleting untracked files.

`qalculate/` was **kept**: `qalc` is installed and `qalc.cfg` is live. The
original audit assumed `libqalculate` was missing; it was installed in Phase 1.

Keep `wlogout/`: it is the only power menu, bound to `SUPER+CTRL+Q`.
Keep `wal/`, `theme-system/`, `themes/`, `qt6ct/`: they are live.

## Phase 3 — Remove redundancy

| Item | Evidence | Action |
| --- | --- | --- |
| OpenCode notifier plugin | native attention already covers the same events; plugin loaded twice per log | **done** — removed `plugins` from `opencode.json`, deleted plugin config, state file, and all six WAVs |
| kitty duplicate options | invalid `notify_on_cmd_finish_*_duration` keys | **done** — `notify_on_cmd_finish unfocused 10 notify` |
| `htop` vs `btop` | btop is bound; htop had one history hit | **kept** — you want both |
| `nvtop` vs btop | zero history | **kept** — you want it for GPU monitoring |
| `fastfetch` | not sourced anywhere; one manual hit | **kept** — binary available for manual use; config is not automatic |
| `nwg-look` | GTK settings are hand-written; it produced dead xsettingsd | **done** — removed package and `nwg-look/` config |
| `xsettingsd` | no binary, no unit | remove (already Phase 2) |
| kitty duplicate lines | `enable_audio_bell` twice, `shell_integration` twice | **done** — consolidated |

Phase 3 outcome (2026-12-05): `nwg-look` was removed with its config and
manifest entry, along with the orphaned `xcur2png`. `htop`, `nvtop`, and
`fastfetch` are kept. `xsettingsd` and `wf-recorder` are not installed.

Suggested optional simplification: add a power menu to Quickshell and drop
`wlogout`. That is one less package and one less CSS theme surface, but it is a
feature addition, not a cleanup. Do it only if you want it.

## Phase 4 — Fix broken wires

These are verified failures, not preferences.

| Bug | Evidence | Fix |
| --- | --- | --- |
| Polkit agent path is wrong and no agent is running | `hypr/autostart.lua:30` points at `/usr/lib/polkit-gnome/...` (missing); `hyprpolkitagent` is installed | start `/usr/lib/hyprpolkitagent/hyprpolkitagent` |
| Media keys do nothing | `playerctl` is not installed; three binds call it | install `playerctl` or delete the binds |
| Launcher math returns nothing | `launcher-data.py:433` calls `qalc`; `libqalculate` missing | **fixed** — `libqalculate` installed |
| Screen recording bind does nothing | `wf-recorder` missing; `ALT+PRINT` calls it | install `wf-recorder` or remove the bind |
| Shell startup does duplicate work | `~/.bashrc` sources `bash/bashrc` and then every fragment again; `bash/bashrc` sources `functions` twice | make `~/.bashrc` source only `bash/bashrc`; remove the duplicate |
| `hyprland.conf` is a generated stub | contains `autogenerated=1`, `dolphin`, `hyprlauncher` | leave as fallback; never edit it; document that `hyprland.lua` is the real entrypoint |

## Phase 5 — Theme system fixes

**Done 2026-12-05** on `agent/theme-hardening`.

| Fix | File | Result |
| --- | --- | --- |
| Read `mode`/`current-theme`/`current-wallpaper` with defaults | `apply-theme.sh` | A fresh clone defaults to `static` and `osaka-jade` if present, otherwise the first available theme; dynamic mode falls back to static when the wallpaper is gone. |
| Guard missing wallpaper dir before `find` | `set-theme.sh` | A theme without `~/Pictures/wallpapers/<theme>` still applies its colours. |
| Warn when a theme has no `nvim.txt` | `apply-theme.sh` | Prints a warning and keeps the existing Neovim colourscheme. |
| Relative imports instead of `/home/pbs` | `gtk-3.0/gtk.css`, `gtk-4.0/gtk.css`, `hypr/hyprlock.conf` | GTK imports are relative; hyprlock uses `$HOME`, verified with hyprlang. |
| wlogout colours without an absolute path | `wlogout/style.css` | Imports `theme-system/generated/colors-gtk.css`; wlogout no longer reads the pywal cache directly. |
| Golden-output test for `opencode-theme.py` | `theme-system/tests/` | `--self-test` checks a fixed palette against a SHA-256 golden file and the selected-option invariant. |
| Check `opencode --version` | `render.sh` + `theme-system/opencode-version` | Warns when the installed TUI differs from the tested `2.4.3`. |
| Decide the portal restart | `refresh.sh` | The gsettings toggle and portal restart now run only when `colors-gtk.css` actually changed. |
| Lockscreen size | `generate-lockscreen.sh` | Uses the largest connected monitor (or an explicit size argument) instead of hardcoded `1920x1080`. |
| Theme JSON consistency | `themes/solitude/solitude.json` | Removed two unused keys. |
| Input and dependency checks | `set-wallpaper.sh`, `generate-lockscreen.sh`, `apply-theme.sh` | Missing `wal`/`awww`/`magick` or a bad path fails with a notification instead of a raw shell error. |
| ~~Delete dead `wal/override-special.py` and unused template~~ | `wal/` | **done in Phase 2** |
| ~~Decide `cli.json` vs `tui.json`~~ | `opencode/` | **resolved**: `cli.json` is live; `tui.json` was removed. |

**Keep `opencode-theme.py` in Python.** A bash port would need floating-point
OKLCH math and JSON generation; it would be longer and less reliable. The real
win is a test and a version guard, not a rewrite.

**Testing.** Run `python3 theme-system/opencode-theme.py --self-test`, then
`bash theme-system/render.sh` twice and confirm the generated files are
unchanged. `bash theme-system/try-opencode.sh show` prints the persisted accent
and selected token. After changing a palette, `bash theme-system/refresh.sh`
should only touch GTK/portal when `colors-gtk.css` changed.

## Phase 6 — Performance and "know the machine"

1. **Remove `LIBGL_ALWAYS_SOFTWARE=1` (done 2026-12-05).** It was exported in
   `bash/env`. `eglinfo` showed the flag forces the Wayland EGL platform onto
   `llvmpipe`; without it Mesa uses the Intel iGPU. GLX still reports NVIDIA
   because `__GLX_VENDOR_LIBRARY_NAME=nvidia` selects it. The export is gone;
   the rollback is `export LIBGL_ALWAYS_SOFTWARE=1`. After the 2026-12-05
   reboot the new session starts without it; the session-level renderer check
   is recorded in [`07-performance-baseline.md`](07-performance-baseline.md).
   Per-app checks (Chromium, Electron, OBS, games) are still optional follow-ups.
2. **Measure before/after (done 2026-12-05).** `docs/resource-usage-baseline.md`
   predates Quickshell. The post-cleanup idle baseline is
   [`07-performance-baseline.md`](07-performance-baseline.md): Hyprland
   130.16 MiB PSS, Quickshell 156.03 MiB PSS, Intel Wayland EGL, no failed
   units. The capture tool is tracked at `tools/capture-baseline.sh` and
   symlinked as `~/.local/bin/capture-baseline`.
3. **Package audit (decided 2026-12-05, updated 2026-12-06).** All 216 explicit
   packages were classified in [`08-package-audit.md`](08-package-audit.md). You
   approved 30 packages / 621 MiB recursive for removal (orphans, Packet Tracer,
   `inetutils`, `gum`, `hyprsunset`, `tumbler`, `ffmpegthumbnailer`, `libvips`,
   `appstream`, `wireshark-cli`), kept the X11 set, and kept
   `libva-intel-driver` and `meson`. On 2026-12-06 you removed `protobuf` and
   `bear` yourself; the manifests were refreshed to 200 repo + 14 foreign.
   Packet Tracer user data was backed up to `/tmp/opencode/` and removed. The
   approved `pacman -Rns` set is still pending a sudo run (no passwordless
   sudo in this session).
4. **Systemd audit (done 2026-12-05).** `refresh-rate-switch` is the only
   enabled custom user unit and its script is tracked. There are no user timers;
   the sockets are PipeWire, D-Bus, GPG, p11-kit, and systemd's own. No user
   units are failed. System timers are stock Arch (man-db, shadow, tmpfiles,
   keyring). The portal override selects `hyprland;gtk` with the GTK Settings
   backend; the remaining lines in that file are commented out. The audit also
   found a startup race: the unit ran at `default.target` before
   `dbus-update-activation-environment` imported `HYPRLAND_INSTANCE_SIGNATURE`,
   so `hyprctl` failed and the display stayed at 60 Hz on AC until a manual
   restart. It is now `WantedBy`/`PartOf=hyprland-session.target`, and
   autostart imports the environment before starting that target. Verified on
   the 2026-12-05 reboot: the unit logs `ok` at login and the panel comes up at
   144 Hz with no manual restart.

## Order of execution

```
Phase 0  decide/record        (no file changes)
Phase 1  restore correctness  (track + bootstrap)
Phase 2  dead configs         (delete)
Phase 3  redundancy           (remove plugin/duplicates)
Phase 4  broken wires         (install/fix or remove)
Phase 5  theme hardening      (small edits + test)
Phase 6  performance          (measure, one variable at a time)
```

Do not combine Phase 2 and Phase 4 in one commit. If something breaks, you need
to know whether it was a deleted config or a changed dependency.

## Verification checklist

- [ ] `git status` clean on the working branch
- [ ] `hyprctl configerrors` empty
- [ ] `hyprctl reload` succeeds
- [ ] `systemctl --user list-units --state=failed` empty
- [ ] `qs` starts, bar/OSD/launcher/notifications work
- [ ] `theme-system/set-theme.sh osaka-jade` completes and every consumer
      repaints (GTK, kitty, btop, Hyprland, nvim, OpenCode, hyprlock)
- [ ] `notify-send test` shows one banner
- [ ] an OpenCode permission prompt produces one banner and (optionally) one sound
- [ ] `playerctl`, `qalc`, `wf-recorder`, polkit prompt each work or are removed
- [ ] fresh-clone test passes
