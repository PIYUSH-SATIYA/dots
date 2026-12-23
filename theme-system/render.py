#!/usr/bin/env python3
"""Render every theme consumer from themes/<name>/<name>.json.

Usage: render.py [theme]

The theme defaults to theme-system/current-theme (or osaka-jade on a fresh
clone). Writes theme-system/generated/* and opencode/themes/theme-system.json.
"""

import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

HOME = Path(os.environ.get("HOME", str(Path.home())))
STATE = HOME / ".config" / "theme-system"
THEMES = HOME / ".config" / "themes"
OUT = STATE / "generated"
OPENCODE = HOME / ".config" / "opencode"
OPENCODE_THEME = OPENCODE / "themes" / "theme-system.json"
OPENCODE_THEME_NAME = "theme-system"
DEFAULT_THEME = "osaka-jade"
HEX_DIGITS = set("0123456789abcdef")


def read_state(path):
    try:
        return path.read_text(encoding="utf-8").strip()
    except OSError:
        return ""


def normalize(value, fallback):
    for candidate in (value, fallback):
        digits = str(candidate or "").strip().lstrip("#").lower()
        if len(digits) == 3:
            digits = "".join(ch * 2 for ch in digits)
        if len(digits) == 6 and all(ch in HEX_DIGITS for ch in digits):
            return "#" + digits
    return "#000000"


def load_theme(name):
    path = THEMES / name / f"{name}.json"
    if not path.is_file():
        raise FileNotFoundError(f"theme JSON not found: {path}")

    with path.open(encoding="utf-8") as handle:
        data = json.load(handle)

    special = data.get("special") or {}
    colors = data.get("colors") or {}

    foreground = normalize(special.get("foreground"), colors.get("color15") or "#ffffff")
    background = normalize(special.get("background"), colors.get("color0") or "#000000")
    cursor = normalize(special.get("cursor"), foreground)
    accent = normalize(special.get("accent"), colors.get("color4") or foreground)
    selection_background = normalize(special.get("selection_background"), accent)
    selection_foreground = normalize(special.get("selection_foreground"), background)
    palette = [normalize(colors.get(f"color{i}"), foreground) for i in range(16)]

    return {
        "path": path,
        "bg": background,
        "fg": foreground,
        "cursor": cursor,
        "accent": accent,
        "selection_bg": selection_background,
        "selection_fg": selection_foreground,
        "colors": palette,
    }


def blend(a, b, percent):
    ar, ag, ab = (int(a[i : i + 2], 16) for i in (1, 3, 5))
    br, bg, bb = (int(b[i : i + 2], 16) for i in (1, 3, 5))
    return "#%02x%02x%02x" % (
        (ar * percent + br * (100 - percent)) // 100,
        (ag * percent + bg * (100 - percent)) // 100,
        (ab * percent + bb * (100 - percent)) // 100,
    )


def render_artifacts(theme):
    bg = theme["bg"]
    fg = theme["fg"]
    cursor = theme["cursor"]
    accent = theme["accent"]
    selection_bg = theme["selection_bg"]
    selection_fg = theme["selection_fg"]
    cols = theme["colors"]

    gtk = [
        f"@define-color foreground {fg};",
        f"@define-color background {bg};",
        f"@define-color cursor {cursor};",
    ]
    gtk += [f"@define-color color{i} {cols[i]};" for i in range(16)]
    gtk += [
        f"@define-color theme_fg_color {fg};",
        f"@define-color theme_text_color {fg};",
        f"@define-color theme_bg_color {bg};",
        f"@define-color theme_base_color {bg};",
        f"@define-color theme_selected_bg_color {selection_bg};",
        f"@define-color theme_selected_fg_color {selection_fg};",
        f"@define-color insensitive_fg_color {cols[8]};",
        f"@define-color borders {cols[8]};",
        f"@define-color warning_color {cols[3]};",
        f"@define-color error_color {cols[1]};",
        f"@define-color success_color {cols[2]};",
    ]

    hyprland = (
        "return {\n"
        f'\tactive = "rgba({bg[1:]}ff)",\n'
        f'\tactive_alt = "rgba({accent[1:]}ff)",\n'
        f'\tinactive = "rgba({cols[8][1:]}aa)",\n'
        "}\n"
    )

    hyprlock = [f"$background = rgba({bg[1:]}ff)", f"$foreground = rgba({fg[1:]}ff)", f"$cursor = rgba({cursor[1:]}ff)"]
    hyprlock += [f"$color{i} = rgba({cols[i][1:]}ff)" for i in range(16)]

    btop_map = [
        ("main_bg", bg),
        ("main_fg", fg),
        ("title", accent),
        ("hi_fg", cols[4]),
        ("selected_bg", cols[0]),
        ("selected_fg", fg),
        ("inactive_fg", cols[8]),
        ("graph_text", fg),
        ("proc_misc", cols[6]),
        ("cpu_box", cols[8]),
        ("mem_box", cols[8]),
        ("net_box", cols[8]),
        ("proc_box", cols[8]),
        ("div_line", cols[8]),
        ("temp_start", cols[2]),
        ("temp_mid", cols[3]),
        ("temp_end", cols[1]),
        ("cpu_start", cols[2]),
        ("cpu_mid", cols[3]),
        ("cpu_end", cols[1]),
        ("free_start", cols[1]),
        ("free_mid", cols[3]),
        ("free_end", cols[2]),
        ("cached_start", cols[4]),
        ("cached_mid", cols[6]),
        ("cached_end", cols[2]),
        ("available_start", cols[1]),
        ("available_mid", cols[3]),
        ("available_end", cols[2]),
        ("used_start", cols[2]),
        ("used_mid", cols[3]),
        ("used_end", cols[1]),
        ("download_start", cols[2]),
        ("download_mid", cols[6]),
        ("download_end", cols[4]),
        ("upload_start", cols[3]),
        ("upload_mid", cols[1]),
        ("upload_end", cols[5]),
        ("process_start", cols[2]),
        ("process_mid", cols[5]),
        ("process_end", cols[1]),
    ]
    btop = [f'theme[{key}]="{color}"' for key, color in btop_map]

    chromium = {
        "BrowserThemeColor": blend(bg, cols[8], 60),
        "BrowserColorScheme": "dark",
    }

    kitty = [
        f"background           {bg}",
        f"foreground           {fg}",
        f"cursor               {cursor}",
        f"selection_background {selection_bg}",
        f"selection_foreground {selection_fg}",
        "",
    ]
    kitty += [f"color{i:<16} {cols[i]}" for i in range(16)]

    palette = {
        "special": {
            "background": bg,
            "foreground": fg,
            "cursor": cursor,
            "accent": accent,
            "selection_foreground": selection_fg,
            "selection_background": selection_bg,
        },
        "colors": {f"color{i}": cols[i] for i in range(16)},
    }

    return {
        "colors-gtk.css": "\n".join(gtk) + "\n",
        "hyprland.lua": hyprland,
        "hyprlock.conf": "\n".join(hyprlock) + "\n",
        "btop.theme": "\n".join(btop) + "\n",
        "chromium.json": json.dumps(chromium, indent=2) + "\n",
        "colors-kitty.conf": "\n".join(kitty) + "\n",
        "palette.json": json.dumps(palette, indent=2) + "\n",
    }


def write_if_changed(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    try:
        if path.read_text(encoding="utf-8") == content:
            return
    except OSError:
        pass
    tmp = path.with_name(f".{path.name}.{os.getpid()}.tmp")
    tmp.write_text(content, encoding="utf-8")
    os.replace(tmp, path)


def generate_opencode(theme_path):
    generator = STATE / "opencode-theme.py"
    if not generator.is_file():
        print(f"theme-system: missing {generator}, skipping opencode theme", file=sys.stderr)
        return

    result = subprocess.run(
        [sys.executable, str(generator), str(theme_path), str(OPENCODE_THEME)],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.stdout:
        sys.stdout.write(result.stdout)
    if result.stderr:
        sys.stderr.write(result.stderr)
    if result.returncode != 0:
        print("theme-system: opencode theme generation failed", file=sys.stderr)
        return

    # opencode-theme.py reproduces OpenCode's internal palette derivation. That
    # derivation is not a stable API, so record the version it was verified
    # against and warn loudly when the installed TUI has moved on.
    pinned = read_state(STATE / "opencode-version")
    if pinned and shutil.which("opencode"):
        version = subprocess.run(
            ["opencode", "--version"], capture_output=True, text=True, check=False
        )
        match = re.search(r"\d+\.\d+\.\d+", version.stdout)
        if match and match.group(0) != pinned:
            print(
                f"theme-system: opencode {match.group(0)} != tested {pinned}; "
                "opencode theme format may have changed",
                file=sys.stderr,
            )

    # The generated file is only used when cli.json selects the generated theme.
    # The TUI rewrites cli.json when the theme is changed from /settings, so
    # warn instead of silently rendering a theme OpenCode never loads.
    cli = OPENCODE / "cli.json"
    if cli.is_file():
        try:
            with cli.open(encoding="utf-8") as handle:
                active = (json.load(handle).get("theme") or {}).get("name", "")
        except (OSError, json.JSONDecodeError):
            active = ""
        if active != OPENCODE_THEME_NAME:
            print(
                f'theme-system: opencode theme.name is {active or "unset"}; '
                f'set it to "{OPENCODE_THEME_NAME}" to use the generated theme',
                file=sys.stderr,
            )


def main():
    name = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else read_state(STATE / "current-theme")
    if not name:
        name = DEFAULT_THEME

    try:
        theme = load_theme(name)
    except (OSError, ValueError) as exc:
        print(f"theme-system: {exc}", file=sys.stderr)
        return 1

    for filename, content in render_artifacts(theme).items():
        write_if_changed(OUT / filename, content)
    generate_opencode(theme["path"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
