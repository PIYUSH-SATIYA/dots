# Theme system

Static, deterministic palettes live in `themes/<name>/<name>.json`. Nothing
derives colours from wallpapers and nothing goes through a shared colour cache.
`theme-system/render.py` reads the selected theme JSON and writes the files each
application consumes.

## Pipeline

```
themes/<name>/<name>.json          theme-system/current-theme
        │                                  │
        └──────────────┬───────────────────┘
                       ▼
             theme-system/render.py
                       │
     ┌─────────────────┼──────────────────┬───────────────────┐
     ▼                 ▼                  ▼                   ▼
generated/          generated/         generated/        opencode/themes/
colors-gtk.css      hyprland.lua       palette.json      theme-system.json
colors-kitty.conf   hyprlock.conf      chromium.json
btop.theme
     │
     ▼
theme-system/refresh.sh  (reload running apps)
```

State (ignored by git, defaults on a fresh clone):

| State | File | Default |
| --- | --- | --- |
| Current theme | `theme-system/current-theme` | `osaka-jade` if present, else first theme |
| Current wallpaper | `theme-system/current-wallpaper` | none |
| Neovim colourscheme | `nvim/lua/current_theme.txt` | copied from `themes/<name>/nvim.txt` |

## Theme JSON

Each theme has the same shape (the existing `themes/*/*.json` files are the
source of truth):

```json
{
  "special": {
    "background": "#111c18",
    "foreground": "#C1C497",
    "cursor": "#D7C995",
    "accent": "#509475",
    "selection_foreground": "#111C18",
    "selection_background": "#C1C497"
  },
  "colors": { "color0": "…", "…": "…", "color15": "…" }
}
```

Optional top-level key:

- `"opencode_accent"`: hex colour used only for OpenCode's selected option,
  overriding `special.accent`. There is no separate state file or slot index.

Semantic mapping:

| Source | Used for |
| --- | --- |
| `special.background` / `foreground` / `cursor` | GTK, kitty, btop, Hyprland, hyprlock, Quickshell, OpenCode |
| `special.accent` | Hyprland active gradient, btop title, OpenCode selected option, Quickshell accent |
| `special.selection_background` / `selection_foreground` | GTK selected rows, kitty selection, `palette.json` |
| `colors.color0..color15` | ANSI palette for kitty/Hyprland/hyprlock/btop/GTK/Quickshell/OpenCode |

`colors-gtk.css` and `colors-kitty.conf` are rendered from these fields directly;
`palette.json` keeps the `{ "special": {…}, "colors": {…} }` shape Quickshell's
`Colors.qml` already reads. Chromium keeps the existing 60/40 blend of
`background` and `color8` for the browser toolbar.

## Files

| File | Role |
| --- | --- |
| `apply-theme.sh` | Validate/default `current-theme`, copy `themes/<name>/nvim.txt` to `nvim/lua/current_theme.txt`, run `refresh.sh`. |
| `set-theme.sh` | Select a theme, apply it, then pick a random wallpaper from `~/Pictures/wallpapers/<theme>` if that directory has images. |
| `set-wallpaper.sh` | Set the wallpaper with `awww`, update `current-wallpaper`, rebuild the darkened lockscreen. Does **not** touch colours. |
| `generate-lockscreen.sh` | Crop and darken the lockscreen wallpaper for the largest monitor. |
| `render.py` | Read the theme JSON and atomically rewrite `generated/*` plus the OpenCode theme. Only rewrites files whose content changed. |
| `opencode-theme.py` | Reproduces OpenCode's system-theme derivation for a theme JSON, then pins the selected option to `special.accent` (or `opencode_accent`). Has a `--self-test` golden check. |
| `refresh.sh` | Run `render.py`, then signal/reload kitty, btop, OpenCode, Hyprland, Neovim, GTK, and Chromium. |

`theme-system/generated/` and `opencode/themes/theme-system.json` are ignored by
git and rebuilt by `render.py`; `set-theme.sh` and `refresh.sh` are the normal
entry points.

### Consumers and reloads

| Consumer | File | Reload |
| --- | --- | --- |
| GTK 3/4 | `generated/colors-gtk.css` (imported by `gtk-3.0/gtk.css`, `gtk-4.0/gtk.css`) | gsettings toggle + portal restart, only when CSS changed |
| Hyprland | `generated/hyprland.lua` via `hypr/looknfeel.lua` | `hyprctl reload` |
| hyprlock | `generated/hyprlock.conf` via `source` | next lock |
| kitty | `generated/colors-kitty.conf` via `include` | `SIGUSR1` |
| Quickshell | `generated/palette.json` (file watcher) | automatic on file change |
| btop | `generated/btop.theme` via `btop/themes/current.theme` | `SIGUSR2` |
| Neovim | `nvim/lua/current_theme.txt` → `colorscheme` via `themes/<name>/nvim.txt` | `--remote-expr` on running servers |
| OpenCode | `opencode/themes/theme-system.json`, selected by `opencode/cli.json` `theme.name = "theme-system"` | `SIGUSR2` |
| Chromium | copied `generated/chromium.json` → `/etc/chromium/policies/managed/theme.json` | policy refresh |
| wlogout | `generated/colors-gtk.css` via relative import | next open |

Neovim uses one colourscheme name per theme (`nvim.txt`); all six theme plugins
are loaded lazily by `nvim/lua/plugins/all-themes.lua`. There is no pywal
plugin, watcher, highlight-relinking hook, or mode branch in Neovim.

## Verification

```sh
python3 theme-system/opencode-theme.py --self-test
python3 -m py_compile theme-system/render.py theme-system/opencode-theme.py \
  quickshell/scripts/launcher-data.py
bash -n theme-system/*.sh
bash theme-system/apply-theme.sh
```

`render.py <theme>` is deterministic: running it twice for any theme produces
byte-identical generated files. `render.py` warns when the installed `opencode`
version differs from `theme-system/opencode-version`, or when
`opencode/cli.json` does not select `theme-system`.

## Differences from Omarchy

Omarchy (`omacom/omarchy`) was used as the reference for a static theme
architecture: a theme is a palette directory, templates regenerate per-app
configuration, and a setter swaps the active theme without wallpaper-derived
colours. This repo deliberately keeps a smaller version:

1. **Palette format**: a single JSON file (`themes/<name>/<name>.json`) with
   `special` + `color0..color15`, not a TOML `colors.toml` with extra
   background/foreground steps (`dark_background`, `muted`, etc.). This matches
   the existing files and avoids converting them.
2. **No template engine**: `render.py` writes fixed artifacts with Python
   string/JSON generation instead of Omarchy's `{{ token }}` / `{{ mix … }}`
   template language and `default/themed` templates. Six themes do not need a
   generic template layer; adding a consumer means editing `render.py`.
3. **No theme directory swap**: state is two text files (`current-theme`,
   `current-wallpaper`) and a flat `generated/` directory, not a staged
   `current/theme` symlink with generation/atomic-swap/lock machinery. Writes
   are atomic per generated file and skipped when content is unchanged.
4. **Selection and accent honoured directly**: Omarchy's theme format has
   semantic tokens that its templates consume; here `special.accent` drives
   Quickshell/btop/Hyprland/OpenCode and `special.selection_*` drives GTK/kitty.
   Previously pywal dropped both fields.
5. **Quickshell accent**: `Colors.qml` now uses `special.accent` (the declared
   accent, equal to `color4` in all six themes) instead of pywal's `color6`.
   This is an intentional visual change: e.g. osaka-jade's shell accent moves
   from teal `#2dd5b7` to jade `#509475`.
6. **OpenCode**: still uses a generated custom theme because the script has to
   reproduce OpenCode's internal system-theme derivation and fix the unreadable
   selected option. The accent is `special.accent`, optionally overridden by a
   per-theme `"opencode_accent"` hex field — no persisted 0–15 slot file.
7. **Neovim**: uses each theme's native static colourscheme via `nvim.txt`
   (e.g. `bamboo`, `everforest`, `ashen`) rather than generated Neovim colours.
   The pywal16 plugin, `config/wal.lua`, `config/hl_links.lua` relinking, and
   disabled pywal scaffolding were removed; static colourschemes render natively.
8. **Reloads**: uses signals and `nvim --server --remote-expr` rather than
   restarting whole applications; GTK/portal are touched only when the palette
   changes.
9. **Single install tree**: themes live in `~/.config/themes` with no separate
   user/system override paths or git-installed theme merge; all six are tracked
   in this repository.
10. **No wallpaper mode**: the old dynamic/wallpaper-derived option, launcher
    "Wallpaper Theme" tile, `set-dynamic.sh`, `python-pywal`,
    `python-haishoku`, and `python-colorthief` manifests were removed. Changing
    wallpapers only changes the wallpaper and lockscreen.
