#!/usr/bin/env python3
"""Render every theme consumer from themes/<name>/<name>.json.

Usage: render.py [theme]

The theme defaults to theme-system/current-theme (or osaka-jade on a fresh
clone). Writes theme-system/generated/* and opencode/themes/theme-system.json.
"""

import colorsys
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
MIN_HIGHLIGHT_CONTRAST = 4.5
MIN_HIGHLIGHT_DISTANCE = 60.0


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
    title = ensure_contrast(accent, background, 3.0)
    selection_background = normalize(special.get("selection_background"), accent)
    selection_foreground = normalize(special.get("selection_foreground"), background)
    palette = [normalize(colors.get(f"color{i}"), foreground) for i in range(16)]

    # A selected row must remain distinguishable from the page background, and
    # its label must stay readable even on themes whose declared selection pair
    # has too little contrast (e.g. miasma, matte-black).
    if contrast_ratio(selection_background, background) < 1.5:
        selection_background = ensure_contrast(selection_background, background, 1.5)
    selection_foreground = ensure_contrast(selection_foreground, selection_background, 4.5)

    # Muted/disabled text and borders use color8, which is a comment colour in
    # several palettes (everforest/nord are almost background-coloured). Keep
    # them visibly dimmer than foreground without making text disappear.
    dim = ensure_contrast_on(
        palette[8],
        [(background, 2.2), (palette[0], 2.2)],
        toward=[foreground],
    )
    muted = ensure_contrast_on(
        palette[8],
        [(background, 4.5), (palette[0], 3.5)],
        toward=[foreground],
    )

    semantic = {
        "error": pick_semantic_color(palette, background, 0.0, 1),
        "warning": pick_semantic_color(palette, background, 45.0, 3),
        "success": pick_semantic_color(palette, background, 130.0, 2),
    }

    # btop draws keyboard shortcut letters with hi_fg directly beside button
    # labels in title. If both resolve to the same accent, every shortcut hint
    # disappears. Pick another palette colour that is both readable and clearly
    # different from title and main_fg.
    hi_fg = pick_highlight(palette, background, title, foreground)

    unselected_bg = blend(background, foreground, 92)
    unselected_fg = ensure_contrast(foreground, unselected_bg, 4.5)
    gum = {
        "prompt_fg": foreground,
        "selected_fg": selection_foreground,
        "selected_bg": selection_background,
        "unselected_fg": unselected_fg,
        "unselected_bg": unselected_bg,
    }

    return {
        "path": path,
        "bg": background,
        "fg": foreground,
        "cursor": cursor,
        "accent": accent,
        "title": title,
        "selection_bg": selection_background,
        "selection_fg": selection_foreground,
        "colors": palette,
        "dim": dim,
        "muted": muted,
        "semantic": semantic,
        "hi_fg": hi_fg,
        "gum": gum,
    }


def rgb_tuple(color):
    value = color.lstrip("#")
    return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))


def hex_color(values):
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(v))) for v in values)


def relative_luminance(color):
    channels = []
    for value in rgb_tuple(color):
        channel = value / 255.0
        channels.append(channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4)
    return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


def contrast_ratio(a, b):
    la = relative_luminance(a)
    lb = relative_luminance(b)
    if la < lb:
        la, lb = lb, la
    return (la + 0.05) / (lb + 0.05)


def color_distance(a, b):
    ar = rgb_tuple(a)
    br = rgb_tuple(b)
    return sum((x - y) ** 2 for x, y in zip(ar, br)) ** 0.5


def ensure_contrast_on(color, constraints, toward=()):
    """Nudge color only until every (background, minimum ratio) constraint passes.

    Mixing toward white/black and any supplied theme anchors keeps the result as
    close to the requested palette colour as possible.
    """
    if all(contrast_ratio(color, bg) >= minimum for bg, minimum in constraints):
        return color

    poles = [(255, 255, 255), (0, 0, 0)]
    poles += [rgb_tuple(anchor) for anchor in toward]
    base = rgb_tuple(color)
    best = None
    for pole in poles:
        for step in range(1, 101):
            t = step / 100.0
            candidate = hex_color(base[i] * (1 - t) + pole[i] * t for i in range(3))
            if all(contrast_ratio(candidate, bg) >= minimum for bg, minimum in constraints):
                delta = color_distance(candidate, color)
                if best is None or delta < best[0]:
                    best = (delta, candidate)
                break
    if best is not None:
        return best[1]

    def score(candidate):
        return min(contrast_ratio(candidate, bg) / minimum for bg, minimum in constraints)

    return max(("#ffffff", "#000000"), key=score)


def ensure_contrast(color, bg, minimum=4.5):
    return ensure_contrast_on(color, [(bg, minimum)])


def pick_highlight(colors, background, title, foreground):
    def separation(color):
        return min(color_distance(color, title), color_distance(color, foreground))

    eligible = []
    for color in colors:
        ratio = contrast_ratio(color, background)
        delta = separation(color)
        if ratio >= MIN_HIGHLIGHT_CONTRAST and delta >= MIN_HIGHLIGHT_DISTANCE:
            eligible.append((color, ratio, delta))
    if eligible:
        return max(eligible, key=lambda item: (item[2], min(item[1], 12.0)))[0]

    # Prefer a palette colour, but fall back to pure white/black if a future
    # theme's palette has no sufficiently distinct readable colour.
    candidates = list(dict.fromkeys(colors + ["#ffffff", "#000000"]))
    readable = []
    for color in candidates:
        ratio = contrast_ratio(color, background)
        if ratio >= MIN_HIGHLIGHT_CONTRAST:
            readable.append((separation(color), min(ratio, 12.0), color))
    if readable:
        return max(readable)[2]

    color = max(colors, key=lambda item: separation(item) * contrast_ratio(item, background))
    return ensure_contrast(color, background, MIN_HIGHLIGHT_CONTRAST)


def hue_distance(a, b):
    delta = abs(a - b) % 360
    return min(delta, 360 - delta)


def pick_semantic_color(colors, background, target_hue, preferred_index):
    """Pick a readable palette colour for error/warning/success semantics.

    Conventional ANSI slots (1/3/2) are preferred, but some palettes place the
    wrong hue there (osaka-jade color3 is green, matte-black color2 is yellow).
    Score by hue closeness, saturation and contrast so the role still looks and
    reads correctly.
    """
    candidates = []
    for index, color in enumerate(colors):
        ratio = contrast_ratio(color, background)
        if ratio < 3.0:
            continue
        r, g, b = (channel / 255.0 for channel in rgb_tuple(color))
        hue, saturation, _ = colorsys.rgb_to_hsv(r, g, b)
        hue_delta = hue_distance(hue * 360.0, target_hue) if saturation >= 0.05 else 60.0
        score = hue_delta * 2.0 - saturation * 30.0 - min(ratio, 8.0) * 0.5
        if index not in (preferred_index, preferred_index + 8):
            score += 1.5
        candidates.append((score, index, color))
    if not candidates:
        color = colors[preferred_index]
        return ensure_contrast(color, background, 3.0)
    candidates.sort()
    return candidates[0][2]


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
    title = theme["title"]
    selection_bg = theme["selection_bg"]
    selection_fg = theme["selection_fg"]
    cols = theme["colors"]
    dim = theme["dim"]
    muted = theme["muted"]
    semantic = theme["semantic"]
    hi_fg = theme["hi_fg"]
    gum = theme["gum"]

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
        f"@define-color insensitive_fg_color {dim};",
        f"@define-color borders {dim};",
        f"@define-color warning_color {semantic['warning']};",
        f"@define-color error_color {semantic['error']};",
        f"@define-color success_color {semantic['success']};",
    ]

    hyprland = (
        "return {\n"
        f'\tactive = "rgba({bg[1:]}ff)",\n'
        f'\tactive_alt = "rgba({accent[1:]}ff)",\n'
        f'\tinactive = "rgba({dim[1:]}aa)",\n'
        "\tgum = {\n"
        f'\t\tprompt_fg = "{gum["prompt_fg"]}",\n'
        f'\t\tselected_fg = "{gum["selected_fg"]}",\n'
        f'\t\tselected_bg = "{gum["selected_bg"]}",\n'
        f'\t\tunselected_fg = "{gum["unselected_fg"]}",\n'
        f'\t\tunselected_bg = "{gum["unselected_bg"]}",\n'
        "\t},\n"
        "}\n"
    )

    hyprlock = [
        f"$background = rgba({bg[1:]}ff)",
        f"$foreground = rgba({fg[1:]}ff)",
        f"$cursor = rgba({cursor[1:]}ff)",
        f"$error = rgba({semantic['error'][1:]}ff)",
        f"$success = rgba({semantic['success'][1:]}ff)",
    ]
    hyprlock += [f"$color{i} = rgba({cols[i][1:]}ff)" for i in range(16)]

    btop_map = [
        ("main_bg", bg),
        ("main_fg", fg),
        ("title", title),
        ("hi_fg", hi_fg),
        ("selected_bg", selection_bg),
        ("selected_fg", selection_fg),
        ("inactive_fg", dim),
        ("graph_text", fg),
        ("meter_bg", dim),
        ("proc_misc", cols[6]),
        ("cpu_box", dim),
        ("mem_box", dim),
        ("net_box", dim),
        ("proc_box", dim),
        ("div_line", dim),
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
        ("proc_pause_bg", selection_bg),
        ("proc_follow_bg", selection_bg),
        ("proc_banner_bg", selection_bg),
        ("proc_banner_fg", selection_fg),
        ("followed_bg", selection_bg),
        ("followed_fg", selection_fg),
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
        "derived": {
            "muted": muted,
            "dim": dim,
            "error": semantic["error"],
            "warning": semantic["warning"],
            "success": semantic["success"],
        },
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
