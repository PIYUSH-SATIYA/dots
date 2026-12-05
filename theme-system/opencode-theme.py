#!/usr/bin/env python3
"""
Generate an OpenCode V2 theme by mapping pywal's 16 ANSI colours directly
into OpenCode's token tree.

Each hue scale is a plain shade ramp of one pywal anchor (400 = the raw
colour, 100..300 tinted toward the foreground, 500..900 shaded toward the
background), and the neutral scale runs from the background (900) to the
foreground (100). It does NOT reproduce OpenCode's internal system-theme
derivation, so it follows pywal exactly instead of drifting with OpenCode.

The selected permission/question option is a raw pywal accent, chosen by
index. The index is persisted in theme-system/opencode-accent so a later
wallpaper change keeps the same choice.

Usage:
    opencode-theme.py [palette.sh] [output.json] [accent_index]
    opencode-theme.py --self-test

accent_index picks which pywal colour (0-15) fills the selected
permission/question option. Default 4 (the usual accent).
"""

import json
import os
import sys

STEPS = [100, 200, 300, 400, 500, 600, 700, 800, 900]

# ANSI slot -> OpenCode base hue name. pywal writes color0..color15; the
# normal slots 1..6 are red, green, yellow, blue, magenta, cyan.
HUE_SLOTS = {
    "red": 1,
    "green": 2,
    "yellow": 3,
    "blue": 4,
    "purple": 5,
    "cyan": 6,
}


def rgb(h):
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def hexs(r, g, b):
    return "#%02x%02x%02x" % (
        max(0, min(255, round(r))),
        max(0, min(255, round(g))),
        max(0, min(255, round(b))),
    )


def mix(a, b, t):
    ar, ag, ab = rgb(a)
    br, bg, bb = rgb(b)
    return hexs(ar + (br - ar) * t, ag + (bg - ag) * t, ab + (bb - ab) * t)


def gray_scale(bg, fg):
    # 900 = background, 100 = foreground.
    return {str(step): mix(bg, fg, (900 - step) / 800.0) for step in STEPS}


def hue_scale(color, bg, fg):
    # 400 = raw colour; lower steps tint toward fg, higher steps shade to bg.
    out = {"400": color}
    for step, t in ((100, 0.75), (200, 0.55), (300, 0.30)):
        out[str(step)] = mix(color, fg, t)
    for step, t in ((500, 0.30), (600, 0.50), (700, 0.65),
                    (800, 0.80), (900, 0.90)):
        out[str(step)] = mix(color, bg, t)
    return out


def read_palette(path):
    vals = {}
    for line in open(path, encoding="utf-8", errors="replace"):
        line = line.strip()
        if "=" not in line:
            continue
        k, v = line.split("=", 1)
        if k in ("background", "foreground") or (k.startswith("color") and k[5:].isdigit()):
            vals[k] = v.strip().strip("'\"")
    return {
        "bg": vals.get("background", "#000000"),
        "fg": vals.get("foreground", "#ffffff"),
        "c": [vals.get("color%d" % i, "#000000") for i in range(16)],
    }


def base_tree(accent_hex, bg_hex):
    return {
        "categorical": ["red", "green"],
        "text": {
            "base": "$hue.neutral.100",
            "muted": "$hue.neutral.200",
            "faint": "$hue.neutral.300",
            "action": {
                "primary": {"base": "$text.base", "$disabled": "$text.faint",
                            "$focused": bg_hex, "$selected": "$hue.interactive.400"},
                "secondary": {"base": "$text.muted", "$hovered": "$text.base",
                              "$focused": "$hue.interactive.200"},
                "destructive": {"base": bg_hex, "$disabled": "$text.faint"},
            },
            "formfield": {"base": "$text.base", "$hovered": "$hue.interactive.400",
                          "$focused": "$hue.interactive.400",
                          "$pressed": "$hue.interactive.400",
                          "$disabled": "$text.faint", "$selected": "$hue.interactive.400"},
            "feedback": {
                "error": {"base": "$hue.red.400"},
                "warning": {"base": "$hue.yellow.400"},
                "success": {"base": "$hue.green.400"},
                "info": {"base": "$hue.cyan.400"},
            },
        },
        "background": {
            "base": "$hue.neutral.900",
            "raised": {"base": "$hue.neutral.700", "high": "$hue.neutral.600",
                       "max": "$hue.neutral.500"},
            "action": {
                "primary": {"base": "transparent", "$hovered": "$hue.neutral.700",
                            "$focused": accent_hex, "$selected": "transparent"},
                "secondary": {"base": "transparent"},
                "destructive": {"base": "$hue.red.400"},
            },
            "formfield": {"base": "$background.base"},
            "feedback": {k: {"base": "$background.base"}
                         for k in ("error", "warning", "success", "info")},
        },
        "border": {"base": "$hue.neutral.600"},
        "scrollbar": {"base": "$hue.neutral.500"},
        "diff": {
            "text": {"added": "$hue.green.400", "removed": "$hue.red.400",
                     "context": "$hue.neutral.400", "hunkHeader": "$hue.neutral.400"},
            "background": {"added": "$hue.green.900", "removed": "$hue.red.900",
                           "context": "$hue.neutral.900"},
            "highlight": {"added": "$hue.green.300", "removed": "$hue.red.300"},
            "lineNumber": {
                "text": "$hue.neutral.200",
                "background": {"added": "$hue.green.800",
                               "removed": "$hue.red.800"},
            },
        },
        "syntax": {
            "comment": "$hue.neutral.200",
            "keyword": "$hue.purple.400",
            "function": "$hue.blue.400",
            "variable": "$hue.neutral.100",
            "string": "$hue.green.400",
            "number": "$hue.yellow.400",
            "type": "$hue.cyan.400",
            "operator": "$hue.cyan.400",
            "punctuation": "$hue.neutral.100",
        },
        "markdown": {
            "text": "$hue.neutral.100",
            "heading": "$hue.neutral.100",
            "link": "$hue.blue.400",
            "linkText": "$hue.cyan.400",
            "code": "$hue.green.400",
            "blockQuote": "$hue.yellow.400",
            "emphasis": "$hue.yellow.400",
            "strong": "$hue.neutral.100",
            "horizontalRule": "$hue.neutral.600",
            "listItem": "$hue.blue.400",
            "listEnumeration": "$hue.cyan.400",
            "image": "$hue.blue.400",
            "imageText": "$hue.cyan.400",
            "codeBlock": "$hue.neutral.100",
        },
        "@dialog": {"background": {
            "base": "$background.raised.base",
            "action": {"primary": {"$hovered": "$background.raised.max"},
                       "secondary": {"$hovered": "$background.raised.max"}},
        }},
    }


def build(pal, accent_index):
    bg, fg, c = pal["bg"], pal["fg"], pal["c"]
    accent = c[accent_index] if 0 <= accent_index < len(c) else c[4]

    hue = {"gray": gray_scale(bg, fg)}
    for name, slot in HUE_SLOTS.items():
        hue[name] = hue_scale(c[slot], bg, fg)
    hue["accent"] = "$hue.cyan"
    hue["interactive"] = "$hue.cyan"
    hue["neutral"] = "$hue.gray"

    base = base_tree(accent, bg)
    dark = dict(base)
    dark["hue"] = hue
    return {"base": base, "dark": dark}


def self_test():
    fixture = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                           "tests", "palette-fixture.sh")
    pal = read_palette(fixture)
    for idx in (0, 1, 4, 6, 15):
        tree = build(pal, idx)
        selected = tree["base"]["background"]["action"]["primary"]["$focused"]
        assert selected == pal["c"][idx], (idx, selected)
        assert tree["dark"]["hue"]["neutral"] == "$hue.gray"
        json.dumps(tree)
    print("PASS: opencode-theme.py self-test")


def main():
    args = sys.argv[1:]
    if args[:1] == ["--self-test"]:
        self_test()
        return

    pal_path = args[0] if len(args) > 0 else os.path.expanduser("~/.cache/wal/colors.sh")
    out_path = args[1] if len(args) > 1 else os.path.expanduser("~/.config/opencode/themes/pywal.json")
    accent_index = int(args[2]) if len(args) > 2 else 4

    pal = read_palette(pal_path)
    data = json.dumps(build(pal, accent_index), indent=1) + "\n"
    tmp = out_path + ".tmp"
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(data)
    os.replace(tmp, out_path)


if __name__ == "__main__":
    main()
