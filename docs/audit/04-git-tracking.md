# 04 — Git tracking and fresh-machine restore

The repo is the right idea, but it currently backs up a mix of **source config**,
**generated state**, **machine-local app data**, and leaves several
restore-critical files out.

## Current state

| Item | Value |
| --- | --- |
| Remote | `github.com/PIYUSH-SATIYA/dots` — **public** |
| Branch | `agent/restore-config` (audit docs on `agent/config-audit`) |
| Tracked files | 181 before the restore commit; 217 after |
| `.git` | 4.7 MB |
| Worktree | 2.1 GB, almost all ignored browser/IDE profiles |
| Packages | 215 explicit, 15 foreign/AUR, 976 total |

## Status after `agent/restore-config`

Fixed in commit `07f0d71`:

- `github-copilot/` is untracked and ignored; the local credential store stays
  on disk.
- `themes/*/nvim.txt` and OpenCode `agents/`, `skills/`, and `cli.json` are
  tracked.
- `~/.bashrc`, `~/.bash_profile`, and `~/.gitconfig` are symlinks into the repo.
- `refresh-rate-switch` is tracked; the unit uses the repo path and the enable
  symlink is relative.
- `playerctl` and `libqalculate` are installed.
- The polkit autostart path is corrected.
- Package manifests are frozen at the 2026-12-05 cutoff: 203 repo packages and
  14 foreign/AUR packages.

Still open: fonts/icons/wallpapers and the remaining generated/local files below.

## Findings

| Sev | Finding | Evidence | Fix |
| --- | --- | --- | --- |
| **HIGH** | Your OpenCode **agents and skills are not backed up**. `opencode/*` ignores everything, and only four files were added before that rule. | `find opencode/agents` = 3 files, `opencode/skills` = 18; `git check-ignore` matches all | add allowlist negations for `agents/`, `skills/`, `cli.json`, `tui.json` |
| **HIGH** | `themes/*/nvim.txt` are ignored, so theme→Neovim mappings are lost on clone. | `.gitignore:73`; `git ls-files themes` has only JSON | remove the ignore, track the six files |
| **HIGH** | Theme state files are ignored, but `apply-theme.sh` requires them under `set -e`. | `.gitignore:72-75`; `apply-theme.sh:7-9` | seed defaults in bootstrap, or make scripts tolerate missing state |
| **HIGH** | The refresh-rate service runs a script that is not in the repo, and the enabled symlink is absolute. | unit `ExecStart=%h/.local/bin/refresh-rate-switch`; `~/.local/bin/refresh-rate-switch` untracked; symlink → `/home/pbs/.config/...` | add the script under `home/.local/bin/`; enable via bootstrap instead of tracking the symlink |
| **RESOLVED** | No package manifest. A fresh install could not reproduce the stack. | frozen 2026-12-05: 203 repo + 14 foreign | `packages/pacman-explicit.txt`, `packages/aur-foreign.txt` |
| **HIGH** | Shell/global files are outside the repo: `~/.bashrc`, `~/.bash_profile`, `~/.gitconfig`. | they exist but are untracked | add a `home/` overlay + bootstrap |
| **MED** | `github-copilot/auth.db` is tracked. The committed blob is an **empty** 4 KB SQLite shell (no token rows); the live token lives in the untracked WAL and was checkpointed into the working file during this audit. | `git show HEAD:...` has no tables; working file is now modified | `git rm --cached`, ignore `github-copilot/`, keep the local file |
| **MED** | `chromium-flags.conf` contains an OAuth client secret. It looks like Chromium's built-in shared client credential, not a personal one, but it is public. | `--oauth2-client-secret` (24 chars) | if you generated it, rotate; otherwise leave, but do not add real secrets here |
| **PARTLY RESOLVED** | Generated/local files were tracked. `go/telemetry/mode` and `uv/uv-receipt.json` were removed in Phase 2. `htop/htoprc` and `nvtop/interface.ini` stay intentionally with their apps. `nvim/temp-opencode-install.txt` is still tracked. | `git ls-files` | `git rm --cached nvim/temp-opencode-install.txt` |
| **MED** | Absolute `/home/pbs` paths break a different username. | GTK imports, hyprlock, wlogout, `QtProject.conf`, systemd symlink | relative paths; bootstrap |
| **MED** | `opencode/service.json` contains a password and is ignored — keep it that way. | `git check-ignore` matches | never unignore the whole directory |
| **LOW** | `.gitignore` has a duplicate `opencode/node_modules/` and a broad `mozilla/` that makes earlier Firefox rules redundant. | `sort .gitignore \| uniq -d` | restructure by category |
| **LOW** | Tracked app state: `pavucontrol.ini`, `nvtop/interface.ini`, and `qalculate/qalc.cfg`. `QtProject.conf` was removed in Phase 2. | `git ls-files` | optional untrack; keep `qalc.cfg` (live) |

## What should be tracked

- `themes/*/nvim.txt`
- `opencode/agents/**`, `opencode/skills/**`, `opencode/cli.json`
- `home/.bashrc`, `home/.bash_profile`, `home/.gitconfig` (sanitized), `home/.local/bin/refresh-rate-switch`
- `tools/capture-baseline.sh` (linked as `~/.local/bin/capture-baseline`)
- `packages/pacman-explicit.txt`, `packages/aur-foreign.txt`
- `README.md`, `bootstrap.sh`
- Already correct: `hypr/**`, `quickshell/**`, `theme-system/*.sh`, `theme-system/opencode-version`, `theme-system/tests/`, `wal/`, `bash/*`, `kitty/*`, `gtk-*`, `qt6ct`, `systemd/user/*.service`, `xdg-desktop-portal`, `mimeapps.list`, `nvim/lazy-lock.json`

## What should be untracked

```bash
# credentials / generated / local state
git rm --cached github-copilot/auth.db github-copilot/versions.json
git rm --cached nvim/temp-opencode-install.txt
# go/telemetry/mode and uv/uv-receipt.json were removed in Phase 2

# absolute enablement symlink (bootstrap should enable it)
git rm --cached systemd/user/default.target.wants/refresh-rate-switch.service
```

`git rm --cached` keeps the file on disk. Do not run it blindly; commit the
result and verify `git status`.

## Restore gaps

| Gap | Size / detail | Recommendation |
| --- | --- | --- |
| Packages | 215 explicit, 15 foreign | export manifests; install with `pacman -S --needed - < list` and `yay -S --needed - < aur` |
| Fonts | `~/.local/share/fonts` = 261 MB | package what is packaged; back up the rest separately |
| Icons/cursors | `~/.icons` = 477 MB; `Bibata-Modern-Ice` has no owning package | install from package or keep a separate archive |
| Wallpapers | `~/Pictures/wallpapers` = 88 MB, 42 files | not suitable for git; keep a separate backup or a download script |
| Theme state | `mode`, `current-theme`, `current-wallpaper` | not needed: `apply-theme.sh` defaults to `static` + `osaka-jade` if present, otherwise the first available theme; seed a wallpaper only for dynamic mode |
| Generated theme | `generated/*`, `~/.cache/wal/*` | rebuild with `set-wallpaper.sh` / `set-theme.sh` |
| Systemd | only `refresh-rate-switch` enabled | bootstrap: `systemctl --user daemon-reload && systemctl --user enable --now ...` |
| Shell | `~/.bashrc` wrapper | add to `home/` overlay |
| Hardware | `eDP-1`, 1920×1080, `/sys/class/power_supply/ACAD/online`, 144 Hz | document as machine-specific; make scripts detect or fail clearly |

## Proposed `.gitignore` shape

Keep it grouped and keep negations **after** broad excludes:

```gitignore
# app caches / profiles (never portable)
chromium/
google-chrome/
BraveSoftware/
Code/
Cursor/
Antigravity*/
libreoffice/
mozilla/
obs-studio/
discord/
spotify/
pulse/
cache/
GPUCache/
*.log
*.tmp

# credentials / telemetry
github-copilot/

# generated runtime state
dconf/user
kdeglobals
htop/htoprc*
nvim/temp-*
nvim/lua/current_theme.lua
nvim/lua/current_theme.txt
theme-system/current-theme
theme-system/current-wallpaper
theme-system/mode
theme-system/generated/
opencode/themes/pywal.json

# OpenCode: ignore the directory, then allow the config you want
opencode/*
!opencode/agents/
!opencode/skills/
!opencode/plugins/
!opencode/cli.json
!opencode/opencode.json
!opencode/AGENTS.md
# opencode/service.json stays ignored (contains a password)

# keep this tracked
# themes/*/nvim.txt
```

## Minimal restore sequence

1. Install packages from the manifests; install AUR with `yay`.
2. Clone the repo to `~/.config` (or copy it there). Do not clone into a
   non-empty `~/.config` without checking what is already present.
3. Link the home files that live in the repo:

   ```bash
   ln -sfn ~/.config/bash/bashrc ~/.bashrc
   ln -sfn ~/.config/bash/bash_profile ~/.bash_profile
   ln -sfn ~/.config/git/config ~/.gitconfig
   ln -sfn ~/.config/systemd/user/refresh-rate-switch.sh ~/.local/bin/refresh-rate-switch
   ln -sfn ~/.config/tools/capture-baseline.sh ~/.local/bin/capture-baseline
   ```

4. Restore fonts, icons, and wallpapers from a separate backup; run
   `fc-cache -f`.
5. Apply a theme. No manual state seeding is required: the script defaults to
   `static` and `osaka-jade` if present, otherwise the first available theme. For dynamic mode, point
   `current-wallpaper` at a real file first.

   ```bash
   ~/.config/theme-system/apply-theme.sh
   # or, for dynamic mode:
   # printf '%s\n' "$HOME/Pictures/wallpapers/osaka-jade/<file>" \
   #   > ~/.config/theme-system/current-wallpaper
   # ~/.config/theme-system/set-dynamic.sh
   ```

6. `systemctl --user daemon-reload && systemctl --user enable --now refresh-rate-switch.service`.
7. Verify the Hyprland entrypoint, monitor name, AC power path, and polkit agent.
8. Log out and back in.

## Security note (corrected)

The committed `github-copilot/auth.db` was an empty schema shell, not a token
dump. The live token is local and was checkpointed into the working file by the
audit's read-only SQLite query. No token was ever pushed. The file is now
untracked and `github-copilot/` is ignored; the local credential store stays on
disk.
