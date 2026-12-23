# 01 — Theme system: how it works and what is wrong

> Historical audit (2026-12-07) of the pywal pipeline. Pywal and dynamic mode
> have since been removed; see [`docs/theme-system.md`](../theme-system.md) for
> the current static architecture.

The theme system is a thin pipeline around **pywal**. pywal turns one colour
source (a static theme JSON or a wallpaper) into a cache of colours; this repo
then renders those colours into the formats each program expects, and asks
running programs to reload.

## Pipeline

```
                 static mode                         dynamic mode
        themes/<name>/<name>.json                 ~/Pictures/wallpapers/...
                     │                                   │
                     └──────────────┬────────────────────┘
                                    ▼
                          pywal (`wal -f` / `wal -i`)
                                    │
                     ~/.cache/wal/colors.sh, colors.json,
                     colors-kitty.conf, colors-waybar.css ...
                                    │
                                    ▼
                     theme-system/render.sh  (render_theme)
                                    │
        ┌───────────────┬───────────┼────────────┬──────────────┐
        ▼               ▼           ▼            ▼              ▼
 generated/        generated/   generated/   generated/     generated/
 colors-gtk.css    btop.theme   hyprland.lua hyprlock.conf  chromium.json
        │               │           │            │              │
   GTK 3/4          btop        Hyprland     hyprlock      Chromium policy
   (import)         (symlink)    (dofile)     (source)
                                    │
                                    ▼
                     theme-system/refresh.sh (reload running apps)
                     kitty SIGUSR1 · btop SIGUSR2 · opencode SIGUSR2
                     nvim --remote-expr · hyprctl reload · portal restart
                                    │
                                    ▼
                     theme-system/opencode-theme.py → opencode/themes/pywal.json
```

Quickshell is separate: `quickshell/services/Colors.qml` watches
`~/.cache/wal/colors.json` directly. It does not read `generated/`.

## Source of truth

| Thing | Where |
| --- | --- |
| Current mode | `theme-system/mode` (`static` / `dynamic`) |
| Current static theme | `theme-system/current-theme` |
| Current wallpaper | `theme-system/current-wallpaper` |
| Palette | `~/.cache/wal/colors.*` (pywal output) |
| Static palettes | `themes/<name>/<name>.json` |
| Neovim colourscheme per theme | `themes/<name>/nvim.txt` → copied to `nvim/lua/current_theme.txt` |
| Generated artifacts | `theme-system/generated/` (ignored, rebuilt) |
| OpenCode palette | `opencode/themes/pywal.json` (ignored, rebuilt); only loaded when `opencode/cli.json` sets `theme.name` to `pywal` |
| OpenCode accent index | `theme-system/opencode-accent` (ignored; 0–15, default 4) |

The four state files (`mode`, `current-theme`, `current-wallpaper`,
`opencode-accent`) are **ignored by git**. A fresh clone therefore has no state
and the scripts fall back to defaults (see Findings).

## File by file

| File | What it does | Inputs → outputs | Called by |
| --- | --- | --- | --- |
| `apply-theme.sh` | Entry point for "apply current state". Runs pywal, copies nvim mapping, calls `refresh.sh`. | state files → pywal cache, `nvim/lua/current_theme.txt` | `set-dynamic.sh`, `set-wallpaper.sh`, manual |
| `set-theme.sh` | Select a static theme, pick a random wallpaper from `~/Pictures/wallpapers/<theme>`, then set wallpaper. | theme name → `mode`, `current-theme`, wallpaper | user / launcher |
| `set-dynamic.sh` | Select dynamic mode and re-apply. | — → `mode=dynamic` | user / launcher |
| `set-wallpaper.sh` | Pick or accept a wallpaper, set it with `awww`, re-apply colours, regenerate lockscreen. | path → `current-wallpaper`, awww, generated files | `set-theme.sh`, launcher |
| `refresh.sh` | Re-render colours and tell running programs to reload. | pywal cache → signals / restarts | `apply-theme.sh` |
| `render.sh` | The actual renderer: parses `colors.sh`, writes GTK/btop/Hyprland/hyprlock/Chromium files, calls the OpenCode generator. | `colors.sh` → `generated/*` | `refresh.sh` |
| `generate-lockscreen.sh` | Crops + darkens the wallpaper for hyprlock using the largest monitor's resolution (or an explicit size). | wallpaper → `~/.cache/lockscreen.png` | `set-wallpaper.sh` |
| `opencode-theme.py` | Reimplements OpenCode's system-theme derivation and fixes the unreadable selected option with a raw pywal accent. Has a `--self-test` golden-output mode. | `colors.sh` + accent index → `opencode/themes/pywal.json` | `render.sh`, `try-opencode.sh` |
| `opencode-accent` | Persisted accent slot (0–15) for the selected permission option. | — → `opencode-theme.py` | `render.sh` (read), `try-opencode.sh` (write) |
| `try-opencode.sh` | Change the accent, regenerate, and reload running TUIs without a full refresh. | accent index → `opencode-accent`, theme file | user |
| `opencode-version` | The OpenCode version the theme derivation was verified against. | — | `render.sh` (warning only) |
| `tests/` | Fixed palette + SHA-256 golden file for `opencode-theme.py`. | — | `opencode-theme.py --self-test` |
| `wal/override-special.py` | **Removed in Phase 2.** Dead code; nothing called it. | — | nothing |
| `wal/templates/colors-gtk.css` | **Removed in Phase 2.** Nothing imported its output (GTK imports `generated/colors-gtk.css`). | — | nothing |

## Findings

| Sev | Finding | Status |
| --- | --- | --- |
| **HIGH** | Fresh clone could not apply a theme: `apply-theme.sh` ran `cat mode`/`cat current-wallpaper` under `set -e`, and both files are ignored. | **Fixed**: state is read with defaults; a missing theme falls back to `osaka-jade` if present, otherwise the first available one, and dynamic mode falls back to static when the wallpaper is gone. |
| **HIGH** | `themes/*/nvim.txt` were ignored, so the theme→Neovim mapping was lost on clone. | **Fixed**: all six are tracked. |
| **HIGH** | `set-theme.sh` aborted when `~/Pictures/wallpapers/<theme>` was missing, because `find` failed under `set -e`. | **Fixed**: the directory is checked first; the theme still applies without a wallpaper. |
| **MED** | `opencode-theme.py` reimplements OpenCode internals recovered from the binary, so an update can silently change the derivation. | **Mitigated**: `--self-test` checks a fixed palette against a SHA-256 golden file; `render.sh` warns when `opencode --version` differs from `theme-system/opencode-version`. |
| **FIXED** | Two OpenCode theme configs disagreed: `cli.json` said `pywal`, `tui.json` said `system`. `tui.json` was removed, but the live `cli.json` later drifted back to `theme.name: system`, so the generated `pywal.json` was never loaded and the selected permission option stayed unreadable. | `cli.json` now selects `pywal`; `render.sh` warns when it drifts again. |
| **MED** | Absolute `/home/pbs` paths broke a different username: GTK imports, hyprlock source, wlogout CSS. | **Fixed**: GTK imports are relative, hyprlock uses `$HOME` (verified with hyprlang), and wlogout imports the generated GTK CSS. |
| **MED** | `refresh.sh` restarted `xdg-desktop-portal-gtk` on every refresh, which can interrupt an open file dialog. | **Fixed**: the gsettings toggle and portal restart now run only when `colors-gtk.css` actually changed. |
| **MED** | Chromium policy copy assumed `/etc/chromium/policies/managed` exists and is writable. | **Accepted**: the block already checks `[ -d ... ]` and ignores write failures, so it is a no-op on machines without the policy directory. |
| **RESOLVED** | `wal/override-special.py` was dead. | Removed in Phase 2. |
| **RESOLVED** | `wal/templates/colors-gtk.css` was redundant. | Removed in Phase 2. |
| **LOW** | `solitude.json` had two unused keys (`active_border_color`, `active_tab_background`). | **Fixed**: removed for consistency. |
| **LOW** | `generate-lockscreen.sh` hardcoded `1920x1080`. | **Fixed**: uses the largest monitor from `hyprctl monitors -j`, or an explicit size argument. |
| **LOW** | `apply-theme.sh` silently kept the old Neovim theme when a theme had no `nvim.txt`. | **Fixed**: prints a warning and keeps the current colourscheme. |
| **LOW** | `refresh.sh` sends `SIGUSR2` to btop. | **Verified**: btop's source handles `SIGUSR2` by reloading its config/theme. |
| **INFO** | GTK reload uses a gsettings toggle (set another theme, set it back). | Kept, now gated on a palette change and commented in `refresh.sh`. |

### Testing the theme system

```sh
python3 theme-system/opencode-theme.py --self-test
bash theme-system/render.sh   # run twice; generated files should not change
```

The self-test uses `theme-system/tests/palette-fixture.sh` and compares the
JSON digest with `theme-system/tests/opencode-theme.golden.sha256`; it also
checks the selected-option override for several accent indices. Regenerate the
golden file with `--update-golden` only after reviewing the output diff.

To change the selected accent without a full refresh:

```sh
bash theme-system/try-opencode.sh 4    # persist accent 4, regenerate, reload TUIs
bash theme-system/try-opencode.sh show # current index + selected token
```

## Can `opencode-theme.py` become bash?

**No — keep it Python.** The script does floating-point OKLCH↔sRGB conversion,
cube roots, hue interpolation, contrast-ratio checks, a 12-step binary search,
and JSON generation. Bash has no floating point; an `awk` port would be longer,
slower to read, and easier to get subtly wrong. Python 3 is already required by
`quickshell/scripts/launcher-data.py`, so the dependency is not new. It runs
only when the theme changes, so runtime cost is irrelevant.

If the goal is fewer moving parts, the better move is not a language rewrite but
a **smaller contract**: keep the script, add a golden test for one palette, and
warn loudly if the OpenCode version changes the expected token shape.

## What actually consumes the theme

| Consumer | File | Reload mechanism |
| --- | --- | --- |
| Hyprland borders | `generated/hyprland.lua` via `looknfeel.lua` `dofile` | `hyprctl reload` |
| hyprlock | `generated/hyprlock.conf` via `source` | next lock |
| GTK 3/4 | `generated/colors-gtk.css` via `@import` | gsettings toggle |
| btop | `generated/btop.theme` via `btop/themes/current.theme` symlink | `SIGUSR2` |
| kitty | `~/.cache/wal/colors-kitty.conf` | `SIGUSR1` |
| Quickshell | `~/.cache/wal/colors.json` | file watcher |
| Neovim (static) | `current_theme.txt` colourscheme | `--remote-expr` |
| Neovim (dynamic) | `~/.cache/wal/colors.json` + `config/wal.lua` | ColorScheme autocmd |
| OpenCode | `opencode/themes/pywal.json` | `SIGUSR2` |
| Chromium | `/etc/chromium/policies/managed/theme.json` | policy refresh |
| wlogout | `generated/colors-gtk.css` via relative `@import` | next open |

## Open questions

All Phase 5 questions are resolved:

1. ~~Which OpenCode config is live: `cli.json` or `tui.json`?~~ `cli.json` is
   live; `tui.json` was stale and has been removed.
2. ~~Should wlogout use a generated file instead of pywal's cache?~~ It now
   imports `generated/colors-gtk.css`; no absolute path remains.
3. ~~Is the portal restart needed?~~ Keep it, but only when the GTK palette
   actually changed; the gsettings toggle is not enough for long-running GTK
   apps such as the file chooser.
