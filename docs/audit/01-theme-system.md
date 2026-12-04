# 01 — Theme system: how it works and what is wrong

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

Quickshell is separate: `quickshell/Colors.qml` watches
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
| OpenCode palette | `opencode/themes/pywal.json` (ignored, rebuilt) |

The three state files (`mode`, `current-theme`, `current-wallpaper`) are
**ignored by git**. A fresh clone therefore has no state and the scripts fail
(see Findings).

## File by file

| File | What it does | Inputs → outputs | Called by |
| --- | --- | --- | --- |
| `apply-theme.sh` | Entry point for "apply current state". Runs pywal, copies nvim mapping, calls `refresh.sh`. | state files → pywal cache, `nvim/lua/current_theme.txt` | `set-dynamic.sh`, `set-wallpaper.sh`, manual |
| `set-theme.sh` | Select a static theme, pick a random wallpaper from `~/Pictures/wallpapers/<theme>`, then set wallpaper. | theme name → `mode`, `current-theme`, wallpaper | user / launcher |
| `set-dynamic.sh` | Select dynamic mode and re-apply. | — → `mode=dynamic` | user / launcher |
| `set-wallpaper.sh` | Pick or accept a wallpaper, set it with `awww`, re-apply colours, regenerate lockscreen. | path → `current-wallpaper`, awww, generated files | `set-theme.sh`, launcher |
| `refresh.sh` | Re-render colours and tell running programs to reload. | pywal cache → signals / restarts | `apply-theme.sh` |
| `render.sh` | The actual renderer: parses `colors.sh`, writes GTK/btop/Hyprland/hyprlock/Chromium files, calls the OpenCode generator. | `colors.sh` → `generated/*` | `refresh.sh` |
| `generate-lockscreen.sh` | Crops + darkens the wallpaper for hyprlock. | wallpaper → `~/.cache/lockscreen.png` | `set-wallpaper.sh` |
| `opencode-theme.py` | Reimplements OpenCode's system-theme derivation and fixes the unreadable selected option. | `colors.sh` → `opencode/themes/pywal.json` | `render.sh` |
| `wal/override-special.py` | **Dead code.** Nothing calls it; hardcodes colours. | — | nothing |
| `wal/templates/colors-gtk.css` | pywal template that writes `~/.cache/wal/colors-gtk.css`; **nothing imports that file** (GTK imports `generated/colors-gtk.css`). | template → cache | pywal only |

## Findings

| Sev | Finding | Evidence | Fix |
| --- | --- | --- | --- |
| **HIGH** | Fresh clone cannot apply a theme. `apply-theme.sh` runs `cat mode` and `cat current-wallpaper` before any branch, with `set -e`. Both are ignored/untracked. | `apply-theme.sh:6-7`; `.gitignore:72-75` | read state with defaults; or seed `mode=static`, a theme, and a wallpaper in bootstrap |
| **HIGH** | `themes/*/nvim.txt` are ignored, so the theme→Neovim colourscheme mapping is lost on clone. | `.gitignore:73`; `git ls-files themes` shows only JSON | remove that ignore rule and track the six files |
| **HIGH** | `set-theme.sh` aborts before applying if `~/Pictures/wallpapers/<theme>` is missing. `find` fails under `set -e`. | `set-theme.sh:24-37` | guard with `[ -d ]`, fall back to `apply-theme.sh` |
| **MED** | `opencode-theme.py` reimplements OpenCode internals recovered from the binary. An OpenCode update can silently change the derivation. | file header lines 7-23; `cli.json` theme `pywal` | pin/check `opencode --version`; add a golden-output test; fall back to `system` on mismatch |
| **RESOLVED** | Two OpenCode theme configs disagreed: `cli.json` said `pywal`, `tui.json` said `system`. | `cli.json` is live; changing the theme in `/settings` does not touch `tui.json` | `tui.json` removed |
| **MED** | Absolute `/home/pbs` paths break a different username: GTK imports, hyprlock source, wlogout CSS. | `gtk-3.0/gtk.css:1`, `gtk-4.0/gtk.css:1`, `hypr/hyprlock.conf:1,17`, `wlogout/style.css:1` | relative imports where possible; generate wlogout colours into `theme-system/generated/` |
| **MED** | `refresh.sh` restarts `xdg-desktop-portal-gtk` on every theme change. Can interrupt an open file dialog. | `refresh.sh:67-72` | keep if GTK apps do not repaint otherwise; document the trade-off |
| **MED** | Chromium policy copy assumes `/etc/chromium/policies/managed` exists and is writable. Here it is user-owned; on a fresh machine it is not. | `refresh.sh:44-53`; `ls -ld` shows `pbs users` | make it optional, or install policy with root once and drop the copy |
| **LOW** | `wal/override-special.py` is dead. | no references | delete |
| **LOW** | `wal/templates/colors-gtk.css` is redundant: its output is never imported. | grep: only `generated/colors-gtk.css` is imported | delete the template |
| **LOW** | `solitude.json` has two extra keys (`active_border_color`, `active_tab_background`) that no renderer reads. | key diff across `themes/*/*.json` | remove for consistency |
| **LOW** | `generate-lockscreen.sh` hardcodes `1920x1080`; a different panel gets a wrong crop. | `generate-lockscreen.sh:9-12` | read `hyprctl monitors -j` or accept a size argument |
| **LOW** | `apply-theme.sh` silently keeps the old Neovim theme if a theme has no `nvim.txt`. | `apply-theme.sh:14-18` | warn when the mapping is missing |
| **LOW** | `refresh.sh` sends `SIGUSR2` to btop; support depends on btop's signal handling. | `refresh.sh:18` | verify once; otherwise restart btop or drop the signal |
| **INFO** | GTK theme reload uses a gsettings toggle (set other theme, set back). This is a workaround, not a bug. | `refresh.sh:55-65` | keep, but comment why |

## Can `opencode-theme.py` become bash?

**No — keep it Python.** The script does floating-point OKLCH↔sRGB conversion,
cube roots, hue interpolation, contrast-ratio checks, a 12-step binary search,
and JSON generation. Bash has no floating point; an `awk` port would be longer,
slower to read, and easier to get subtly wrong. Python 3 is already required by
`quickshell/scripts/launcher-data.py`, so the dependency is not new. It runs
only when the theme changes, so runtime cost is irrelevant.

If the goal is fewer moving parts, the better move is not a language rewrite but
a **smaller contract**: keep the script, add a golden test for one palette, and
fail loudly if the OpenCode version changes the expected token shape.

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
| wlogout | `~/.cache/wal/colors-waybar.css` | next open |

## Open questions

1. ~~Which OpenCode config is live: `cli.json` or `tui.json`?~~ Resolved:
   `cli.json` is live; `tui.json` was stale and has been removed.
2. Do you want wlogout to follow the theme through a generated file instead of
   pywal's cache? It would remove the last absolute path in the CSS.
3. Is the portal restart actually needed for your GTK apps, or is the gsettings
   toggle enough?
