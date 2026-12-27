#!/usr/bin/env python3
"""Check that theme rendering does not hide controls or labels.

Every theme is rendered in memory and checked for the contrast collisions that
caused real UI problems: btop shortcut letters matching button labels, selected
rows matching the background, unreadable selections/status colours, and
invisible muted text.

Run: python3 theme-system/tests/check-visibility.py
"""

import importlib.util
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
RENDER_PATH = HERE.parent / "render.py"
spec = importlib.util.spec_from_file_location("theme_render", RENDER_PATH)
render = importlib.util.module_from_spec(spec)
spec.loader.exec_module(render)
# Checks target the repository's tracked themes even when HOME differs (CI).
render.THEMES = REPO / "themes"


def parse_btop(text):
    values = {}
    for line in text.splitlines():
        match = re.match(r'theme\[([^\]]+)\]="(.*)"$', line)
        if match:
            values[match.group(1)] = match.group(2)
    return values


def parse_gtk(text):
    values = {}
    for line in text.splitlines():
        match = re.match(r"@define-color\s+(\S+)\s+([^;]+);", line)
        if match:
            values[match.group(1)] = match.group(2)
    return values


def parse_kitty(text):
    values = {}
    for line in text.splitlines():
        parts = line.split()
        if len(parts) == 2:
            values.setdefault(parts[0], parts[1])
    return values


def parse_foot(text):
    values = {}
    for line in text.splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            values.setdefault(key.strip(), value.strip())
    return values


def rgba_hex(value):
    match = re.match(r"rgba\(([0-9a-fA-F]{6})[0-9a-fA-F]{2}\)", value)
    return "#" + match.group(1).lower() if match else None


def check_theme(name):
    theme = render.load_theme(name)
    art = render.render_artifacts(theme)
    btop = parse_btop(art["btop.theme"])
    gtk = parse_gtk(art["colors-gtk.css"])
    kitty = parse_kitty(art["colors-kitty.conf"])
    foot = parse_foot(art["colors-foot.ini"])
    palette = json.loads(art["palette.json"])
    failures = []

    def ratio(a, b, minimum, label):
        value = render.contrast_ratio(a, b)
        if value + 1e-9 < minimum:
            failures.append(f"{label}: {a} on {b} is {value:.2f} (need {minimum})")

    def distinct(a, b, minimum, label):
        value = render.color_distance(a, b)
        if value < minimum:
            failures.append(f"{label}: {a} vs {b} distance {value:.0f} (need {minimum})")

    # btop: text, shortcut hints, selection, disabled text, banners.
    ratio(btop["main_fg"], btop["main_bg"], 4.5, "btop main text")
    ratio(btop["title"], btop["main_bg"], 3.0, "btop title")
    ratio(btop["hi_fg"], btop["main_bg"], render.MIN_HIGHLIGHT_CONTRAST, "btop shortcut highlight")
    distinct(btop["hi_fg"], btop["title"], render.MIN_HIGHLIGHT_DISTANCE, "btop shortcut vs title")
    distinct(btop["hi_fg"], btop["main_fg"], render.MIN_HIGHLIGHT_DISTANCE, "btop shortcut vs main text")
    ratio(btop["selected_fg"], btop["selected_bg"], 4.5, "btop selected text")
    ratio(btop["selected_bg"], btop["main_bg"], 1.5, "btop selected row")
    for key in ("inactive_fg", "div_line", "cpu_box", "mem_box", "net_box", "proc_box"):
        ratio(btop[key], btop["main_bg"], 2.0, f"btop {key}")
    for key in ("proc_pause_bg", "proc_follow_bg", "proc_banner_bg"):
        ratio(btop["proc_banner_fg"], btop[key], 4.5, f"btop banner vs {key}")
        ratio(btop[key], btop["main_bg"], 1.5, f"btop {key} background")
    ratio(btop["followed_fg"], btop["followed_bg"], 4.5, "btop followed text")

    # GTK: selections, disabled text/borders, semantic colours.
    ratio(gtk["theme_selected_fg_color"], gtk["theme_selected_bg_color"], 4.5, "GTK selected text")
    ratio(gtk["theme_selected_bg_color"], gtk["theme_bg_color"], 1.5, "GTK selected row")
    for key in ("insensitive_fg_color", "borders"):
        ratio(gtk[key], gtk["theme_bg_color"], 2.0, f"GTK {key}")
    for key in ("warning_color", "error_color", "success_color"):
        ratio(gtk[key], gtk["theme_bg_color"], 3.0, f"GTK {key}")
    for a, b in (("error_color", "warning_color"), ("warning_color", "success_color"), ("error_color", "success_color")):
        distinct(gtk[a], gtk[b], 40, f"GTK {a} vs {b}")

    # kitty and foot selection/terminal text.
    kitty_bg = "#" + theme["bg"].lstrip("#")
    ratio(kitty["selection_foreground"], kitty["selection_background"], 4.5, "kitty selected text")
    ratio(kitty["selection_background"], kitty_bg, 1.5, "kitty selected background")
    ratio(kitty["foreground"], kitty["background"], 4.5, "kitty main text")
    foot_bg = "#" + foot["background"]
    ratio("#" + foot["selection-foreground"], "#" + foot["selection-background"], 4.5, "foot selected text")
    ratio("#" + foot["selection-background"], foot_bg, 1.5, "foot selected background")
    ratio("#" + foot["foreground"], foot_bg, 4.5, "foot main text")

    # Quickshell palette: derived colours keep secondary text and status readable.
    special = palette["special"]
    derived = palette["derived"]
    colors = palette["colors"]
    ratio(special["foreground"], special["background"], 4.5, "palette foreground")
    ratio(derived["muted"], special["background"], 4.5, "palette muted on background")
    ratio(derived["muted"], colors["color0"], 3.5, "palette muted on color0 surface")
    ratio(derived["dim"], special["background"], 2.0, "palette dim on background")
    ratio(derived["dim"], colors["color0"], 2.0, "palette dim on color0 surface")
    for key in ("warning", "error", "success"):
        ratio(derived[key], special["background"], 3.0, f"palette {key}")

    # hyprlock check/fail colours.
    hyprlock = art["hyprlock.conf"]
    lock_vars = {}
    for line in hyprlock.splitlines():
        match = re.match(r"\$([a-zA-Z0-9_]+)\s*=\s*(.+)$", line)
        if match:
            lock_vars[match.group(1)] = match.group(2)
    lock_bg = rgba_hex(lock_vars.get("background", ""))
    for key, label in (("error", "hyprlock fail colour"), ("success", "hyprlock success colour")):
        lock_color = rgba_hex(lock_vars.get(key, ""))
        if not lock_color:
            failures.append(f"hyprlock missing ${key}")
        elif lock_bg:
            ratio(lock_color, lock_bg, 3.0, label)

    return failures


def check_wiring():
    """Check that consumers actually use the rendered visibility tokens."""
    failures = []
    hyprlock = (REPO / "hypr" / "hyprlock.conf").read_text(encoding="utf-8")
    if not re.search(r"^\s*check_color\s*=\s*\$success\s*$", hyprlock, re.MULTILINE):
        failures.append("hypr/hyprlock.conf must use check_color = $success")
    if not re.search(r"^\s*fail_color\s*=\s*\$error\s*$", hyprlock, re.MULTILINE):
        failures.append("hypr/hyprlock.conf must use fail_color = $error")

    colors_qml = (REPO / "quickshell" / "services" / "Colors.qml").read_text(encoding="utf-8")
    if "property var derived: ({})" not in colors_qml:
        failures.append("Colors.qml must declare JsonAdapter derived")
    for key in ("muted", "warning", "error", "success"):
        if f"root.derivedColors.{key}" not in colors_qml:
            failures.append(f"Colors.qml must read root.derivedColors.{key}")

    semantic_sites = {
        "quickshell/bar/status/BatteryStatus.qml": ("Colors.error", "Colors.warning"),
        "quickshell/services/SystemMetrics.qml": ("Colors.error", "Colors.warning"),
        "quickshell/notifications/NotificationCard.qml": ("Colors.error",),
        "quickshell/notifications/NotificationCenter.qml": ("Colors.error",),
    }
    for relative, tokens in semantic_sites.items():
        text = (REPO / relative).read_text(encoding="utf-8")
        for token in tokens:
            if token not in text:
                failures.append(f"{relative} must use {token}")
        for raw in ("Colors.color1", "Colors.color2", "Colors.color11"):
            if raw in text:
                failures.append(f"{relative} must not use raw palette slot {raw}")
    return failures


def main():
    wiring_failures = check_wiring()
    failed = bool(wiring_failures)
    if wiring_failures:
        print("FAIL wiring")
        for failure in wiring_failures:
            print(f"  - {failure}")
    else:
        print("PASS wiring")
    themes = sorted(path.name for path in render.THEMES.iterdir() if (path / f"{path.name}.json").is_file())
    if not themes:
        print(f"FAIL: no themes under {render.THEMES}", file=sys.stderr)
        return 1
    for name in themes:
        failures = check_theme(name)
        if failures:
            failed = True
            print(f"FAIL {name}")
            for failure in failures:
                print(f"  - {failure}")
        else:
            print(f"PASS {name}")
    if failed:
        return 1
    print(f"PASS: visibility checks for {len(themes)} themes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
