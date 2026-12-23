#!/usr/bin/env python3
"""
Generate an OpenCode V2 theme that is colour-identical to the built-in
"system" theme for a static theme-system palette, except for the selected
permission/question option.

OpenCode derives its system theme from the terminal palette with this chain
(recovered from the binary):

    EW(palette, mode) -> V1 token object
    De(v1, mode)      -> V2 theme (token tree of $hue.* refs + hue map)
    Pe(v1)            -> { base, light, dark }   (built-in shape)

De() computes background.action.primary.$focused as $hue.interactive.600.
That step is blended toward the background until the *label* is readable;
fill-vs-surface contrast is never considered, so the selected option ends up
the same colour as its row on many palettes (matte-black: #272727 on #272727).

This script reimplements EW + De faithfully and overrides only:
    background.action.primary.$focused -> theme accent (special.accent)
    text.action.primary.$focused       -> raw background (readable label)

A theme JSON may set an optional top-level "opencode_accent" hex value to
override special.accent for OpenCode only.

Usage: opencode-theme.py [theme.json] [output.json]
       opencode-theme.py --self-test
"""

import hashlib
import json
import math
import os
import sys

# ---------------------------------------------------------------- colour utils
def jsround(x):
    return math.floor(x + 0.5)

def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def enc(c):
    return c * 12.92 if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055

def clamp(x, a, b):
    return max(a, min(b, x))

class C:
    __slots__ = ("r", "g", "b", "a")

    def __init__(self, r, g, b, a=1.0):
        self.r, self.g, self.b, self.a = r, g, b, a

    def ints(self):
        return (jsround(self.r * 255), jsround(self.g * 255),
                jsround(self.b * 255), jsround(self.a * 255))

    def hex(self):
        r, g, b, a = self.ints()
        s = "#%02x%02x%02x" % (r, g, b)
        return s if a == 255 else s + "%02x" % a

def from_ints(r, g, b, a=255):
    return C(r / 255, g / 255, b / 255, a / 255)

def from_hex(h):
    h = h.lstrip("#")
    a = int(h[6:8], 16) / 255 if len(h) == 8 else 1.0
    return C(int(h[0:2], 16) / 255, int(h[2:4], 16) / 255,
             int(h[4:6], 16) / 255, a)

def oklch(c):
    r, g, b = lin(c.r), lin(c.g), lin(c.b)
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l, m, s = l ** (1 / 3), m ** (1 / 3), s ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    h = math.degrees(math.atan2(B, A))
    return {"l": L, "c": math.hypot(A, B), "h": h + 360 if h < 0 else h}

def from_lch(o):
    l = clamp(o["l"], 0, 1)
    c = max(0.0, o["c"])
    h = o["h"] % 360

    def srgb(cc):
        a = cc * math.cos(math.radians(h))
        b = cc * math.sin(math.radians(h))
        d = l + 0.3963377774 * a + 0.2158037573 * b
        e = l - 0.1055613458 * a - 0.0638541728 * b
        f = l - 0.0894841775 * a - 1.2914855480 * b
        d, e, f = d ** 3, e ** 3, f ** 3
        return (enc(4.0767416621 * d - 3.3077115913 * e + 0.2309699292 * f),
                enc(-1.2684380046 * d + 2.6097574011 * e - 0.3413193965 * f),
                enc(-0.0041960863 * d - 0.7034186147 * e + 1.7076147010 * f))

    r, g, b = srgb(c)
    if not all(0 <= v <= 1 for v in (r, g, b)):
        for i in range(24):
            r, g, b = srgb(c * 0.9 ** (i + 1))
            if all(0 <= v <= 1 for v in (r, g, b)):
                break
    return C(clamp(r, 0, 1), clamp(g, 0, 1), clamp(b, 0, 1))

def hex_oklch(o):
    return from_lch({"l": clamp(o["l"], 0, 1), "c": max(0.0, o["c"]), "h": o["h"] % 360}).hex()

def contrast(a, b):
    def lum(x):
        return 0.2126 * lin(x.r) + 0.7152 * lin(x.g) + 0.0722 * lin(x.b)
    hi, lo = sorted((lum(a), lum(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)

def interp(m, r, t):
    d = m["h"] if m["c"] > 0.002 else r["h"]
    rd = r["h"] if r["c"] > 0.002 else d
    dl = ((rd - d) % 360 + 540) % 360 - 180
    return {"l": m["l"] + (r["l"] - m["l"]) * t,
            "c": m["c"] + (r["c"] - m["c"]) * t,
            "h": d + dl * t}

# ----------------------------------------------------------------- constants
QH = ["red", "orange", "yellow", "green", "cyan", "blue", "purple"]
ME = ["secondary", "accent", "success", "warning", "primary", "error", "info"]
STEPS = [100, 200, 300, 400, 500, 600, 700, 800, 900]
PT, YT, AT, GE = 0.03, 0.6, 4.5, 0.6

WT = {
    "light": {"red": "#fca5a5", "orange": "#fdba74", "yellow": "#fde047",
              "green": "#86efac", "cyan": "#67e8f9", "blue": "#93c5fd",
              "purple": "#d8b4fe"},
    "dark": {"red": "#b91c1c", "orange": "#c2410c", "yellow": "#a16207",
             "green": "#15803d", "cyan": "#0e7490", "blue": "#1d4ed8",
             "purple": "#7e22ce"},
}
AR = {m: {k: oklch(from_hex(v))["h"] for k, v in d.items()} for m, d in WT.items()}

LR = {
    "dark": {
        "surface": {900: 0, 800: 0.039, 700: 0.057, 600: 0.11, 500: 0.175, 400: 0.253},
        "text": {200: 0.719, 300: 0.538},
        "hueLightness": {100: -0.035, 200: -0.023, 300: -0.003, 600: 0.095,
                         700: 0.071, 800: 0.024, 900: 0.012},
        "hueChroma": {100: 0.1, 200: 0.24, 300: 0.22, 500: 0.64, 600: 0.2,
                      700: 0.14, 800: 0.09, 900: 0.07},
        "hueMid": 0.55,
        "readable": {800: 0.95, 700: 0.92, 600: 0.81, 500: 0.66, 900: 0.99},
        "readableHue": {600: 0.7, 700: 0.82, 800: 0.92, 900: 0.99},
    },
    "light": {
        "surface": {900: 0, 800: -0.015, 700: -0.039, 600: -0.102, 500: -0.145, 400: -0.227},
        "text": {200: 0.688, 300: 0.484},
        "hueLightness": {100: 0.083, 200: 0.13, 300: 0.116, 600: 0.021,
                         700: -0.002, 800: -0.004, 900: -0.008},
        "hueChroma": {100: 0.19, 200: 0.12, 300: 0.16, 500: 0.38, 600: 0.17,
                      700: 0.1, 800: 0.05, 900: 0.02},
        "hueMid": 0.65,
        "readable": {800: 0.96, 700: 0.89, 600: 0.74, 500: 0.64, 900: 0.97},
        "readableHue": {600: 0.78, 700: 0.88, 800: 0.93, 900: 0.97},
    },
}

ANSI = ["#000000", "#800000", "#008000", "#808000", "#000080", "#800080",
        "#008080", "#c0c0c0", "#808080", "#ff0000", "#00ff00", "#ffff00",
        "#0000ff", "#ff00ff", "#00ffff", "#ffffff"]

# ------------------------------------------------------- palette -> V1 (EW)
def mixc(e, r, a):
    return from_ints(jsround((e.r + (r.r - e.r) * a) * 255),
                     jsround((e.g + (r.g - e.g) * a) * 255),
                     jsround((e.b + (r.b - e.b) * a) * 255))

def shades(e, dark):
    out = {}
    d, n, l = e.r * 255, e.g * 255, e.b * 255
    i = 0.299 * d + 0.587 * n + 0.114 * l
    for g in range(1, 13):
        k = g / 12
        if dark and i < 10:
            v = math.floor(k * 0.4 * 255)
            out[g] = from_ints(v, v, v)
            continue
        if not dark and i > 245:
            v = math.floor(255 - k * 0.4 * 255)
            out[g] = from_ints(v, v, v)
            continue
        u = (i + (255 - i) * k * 0.4) / i if dark else i * (1 - k * 0.4) / i
        out[g] = from_ints(math.floor(clamp(d * u, 0, 255)),
                           math.floor(clamp(n * u, 0, 255)),
                           math.floor(clamp(l * u, 0, 255)))
    return out

def muted(e, dark):
    a = 0.299 * e.r * 255 + 0.587 * e.g * 255 + 0.114 * e.b * 255
    if dark:
        n = 180 if a < 10 else min(math.floor(160 + a * 0.3), 200)
        return from_ints(n, n, n)
    d = 75 if a > 245 else max(math.floor(100 - (255 - a) * 0.2), 60)
    return from_ints(d, d, d)

def v1_theme(pal, mode):
    a = from_hex(pal["bg"])
    d = from_hex(pal["fg"])
    n = C(a.r, a.g, a.b, 0.0)
    dark = mode == "dark"

    def pick(idx):
        v = pal["c"][idx] if idx < len(pal["c"]) else None
        return from_hex(v) if v else from_hex(ANSI[idx])

    g = shades(a, dark)
    k = muted(a, dark)
    h = {"red": pick(1), "green": pick(2), "yellow": pick(3), "blue": pick(4),
         "magenta": pick(5), "cyan": pick(6), "redBright": pick(9),
         "greenBright": pick(10)}
    u = 0.22 if dark else 0.14
    s = mixc(a, h["green"], u)
    B = mixc(a, h["red"], u)
    p = g[2]
    G = mixc(p, h["green"], u)
    w = mixc(p, h["red"], u)
    return {
        "primary": h["cyan"], "secondary": h["magenta"], "accent": h["cyan"],
        "error": h["red"], "warning": h["yellow"], "success": h["green"],
        "info": h["cyan"], "text": d, "textMuted": k, "selectedListItemText": a,
        "background": n, "backgroundPanel": g[2], "backgroundElement": g[3],
        "backgroundMenu": g[3], "borderSubtle": g[6], "border": g[7],
        "borderActive": g[8], "diffAdded": h["green"], "diffRemoved": h["red"],
        "diffContext": g[7], "diffHunkHeader": g[7],
        "diffHighlightAdded": h["greenBright"],
        "diffHighlightRemoved": h["redBright"], "diffAddedBg": s,
        "diffRemovedBg": B, "diffContextBg": p, "diffLineNumber": k,
        "diffAddedLineNumberBg": G, "diffRemovedLineNumberBg": w,
        "markdownText": d, "markdownHeading": d, "markdownLink": h["blue"],
        "markdownLinkText": h["cyan"], "markdownCode": h["green"],
        "markdownBlockQuote": h["yellow"], "markdownEmph": h["yellow"],
        "markdownStrong": d, "markdownHorizontalRule": g[7],
        "markdownListItem": h["blue"], "markdownListEnumeration": h["cyan"],
        "markdownImage": h["blue"], "markdownImageText": h["cyan"],
        "markdownCodeBlock": d, "syntaxComment": k,
        "syntaxKeyword": h["magenta"], "syntaxFunction": h["blue"],
        "syntaxVariable": d, "syntaxString": h["green"],
        "syntaxNumber": h["yellow"], "syntaxType": h["cyan"],
        "syntaxOperator": h["cyan"], "syntaxPunctuation": d,
    }

def resolve_v1(v1, mode):
    out = {k: v1[k] for k in v1
           if k not in ("selectedListItemText", "backgroundMenu", "thinkingOpacity")}
    out["selectedListItemText"] = v1.get("selectedListItemText", out["background"])
    out["backgroundMenu"] = v1.get("backgroundMenu", out["backgroundElement"])
    out["_hasSelectedListItemText"] = "selectedListItemText" in v1
    out["thinkingOpacity"] = v1.get("thinkingOpacity", 0.6)
    return out

def link_color(e, r):
    if e.get("_hasSelectedListItemText"):
        return e["selectedListItemText"]
    if e["background"].a != 0:
        return e["background"]
    return from_ints(0, 0, 0) if (0.299 * r.r + 0.587 * r.g + 0.114 * r.b) > 0.5 else from_ints(255, 255, 255)

def dialog_base(e):
    if e["backgroundPanel"].a == 1:
        return "$background.raised.base"
    cand = [e[k] for k in ("backgroundPanel", "backgroundMenu",
                           "backgroundElement", "background") if e[k].a > 0]
    if not cand:
        return "#000000" if (0.299 * e["text"].r + 0.587 * e["text"].g + 0.114 * e["text"].b) > 0.5 else "#ffffff"
    return cand[0].hex()

# ------------------------------------------------------------ hue fallback
def nearest_hue(col):
    r = oklch(col)
    if col.ints()[3] == 0 or r["c"] < PT:
        return None
    ref = AR["light"] if r["l"] >= YT else AR["dark"]
    return min(((q, min(abs(r["h"] - ref[q]), 360 - abs(r["h"] - ref[q])))
                for q in QH), key=lambda x: x[1])

def hue_families(e):
    st = {"byHue": {}, "byToken": {}}
    for tok, col in (("accent", e["accent"]), ("success", e["success"]),
                     ("warning", e["warning"]), ("primary", e["primary"]),
                     ("error", e["error"]), ("info", e["info"]),
                     ("secondary", e["secondary"])):
        i = nearest_hue(col)
        if not i:
            continue
        g = st["byHue"].get(i[0])
        if not (g and g["distance"] <= i[1]):
            st["byHue"][i[0]] = {"color": col, "distance": i[1]}
        st["byToken"][tok] = i[0]
    for tok, col in (("accent", e["accent"]), ("primary", e["primary"])):
        i = nearest_hue(col)
        if not i:
            continue
        st["byHue"][i[0]] = {"color": col, "distance": i[1]}
        st["byToken"][tok] = i[0]
    return st

# ------------------------------------------------------- surface scale (Ft)
def surface_scale(e, mode):
    a = LR[mode]
    opaque = lambda m: m is not None and m.ints()[3] > 0
    n = next((x for x in (e["backgroundElement"], e["backgroundMenu"]) if opaque(x)), None)
    i = next((x for x in ({"step": 900, "color": e["background"]},
                          {"step": 700, "color": e["backgroundPanel"]},
                          {"step": 600, "color": n})
              if x["color"] is not None and opaque(x["color"])), None)
    g = oklch(i["color"]) if i else oklch(from_ints(0, 0, 0) if mode == "dark" else from_ints(255, 255, 255))
    k = g["l"] - (a["surface"][i["step"]] if i else 0)

    def lhs(*ms):
        s = next((m for m in ms if m is not None and opaque(m)), None)
        return oklch(s) if s else g

    u = {900: lhs(e["background"], e["backgroundPanel"], n),
         800: lhs(e["backgroundPanel"], e["background"], n),
         700: lhs(e["backgroundPanel"], e["background"], n),
         600: lhs(n, e["backgroundPanel"], e["background"]),
         500: lhs(n, e["backgroundPanel"], e["background"]),
         400: lhs(n, e["backgroundPanel"], e["background"])}
    G = oklch(e["text"])
    w = {**u[900], "l": k}
    base_contrast = contrast(e["text"], from_hex(hex_oklch(w)))

    def readable(m, target):
        need = max(base_contrast * target, min(AT, base_contrast * 0.95))

        def ok(t):
            return contrast(e["text"], from_hex(hex_oklch(interp(m, w, t)))) >= need

        if ok(0):
            return m
        if not ok(GE):
            return interp(m, w, GE)
        lo, hi = 0.0, GE
        for _ in range(12):
            mid = (lo + hi) / 2
            if ok(mid):
                hi = mid
            else:
                lo = mid
        return interp(m, w, hi)

    s, B, p = {}, {}, {}
    for m in (800, 700, 600, 500, 400):
        S = {**u[m], "l": k + a["surface"][m]}
        E = S if m == 400 else readable(S, a["readable"][m])
        B[m] = S["l"]
        s[m] = E["l"]
        p[str(m)] = hex_oklch(E)
    s[900] = k
    p["900"] = e["background"].hex()
    for m, S in ((800, e["backgroundPanel"]), (700, e["backgroundPanel"]),
                 (600, e["backgroundElement"])):
        if not opaque(S):
            p[str(m)] = S.hex()
    s[100] = G["l"]
    p["100"] = e["text"].hex()
    for m in (200, 300):
        S = interp(w, G, a["text"][m])
        s[m] = S["l"]
        p[str(m)] = hex_oklch(S)
    ke = oklch(e["textMuted"])
    slot = 200 if abs(ke["l"] - s[200]) <= abs(ke["l"] - s[300]) else 300
    s[slot] = ke["l"]
    p[str(slot)] = e["textMuted"].hex()
    return {"scale": p, "lightness": {**s, **B}, "readable": readable}

def hue_ramp(col, mode, scale):
    d = LR[mode]
    n = oklch(col)
    alpha = col.ints()[3]

    def emit(k):
        s = hex_oklch(k)
        return s if alpha == 255 else s + "%02x" % alpha

    def lightness(k):
        return scale["lightness"][k] + d["hueLightness"][k]

    out = {}
    for k in STEPS:
        if k == 400:
            out[str(k)] = col.hex()
            continue
        hh = {"l": (n["l"] + (lightness(600) - n["l"]) * d["hueMid"]) if k == 500 else lightness(k),
              "c": n["c"] * d["hueChroma"][k], "h": n["h"]}
        out[str(k)] = emit(scale["readable"](hh, d["readableHue"][k])) \
            if k in (600, 700, 800, 900) else emit(hh)
    return out

def hue_map(e, sd):
    d = hue_families(e)
    cats = list(dict.fromkeys(d["byToken"][t] for t in ME if t in d["byToken"]))
    hue = {"gray": sd["scale"]}
    for name in QH:
        if name in d["byHue"]:
            hue[name] = hue_ramp(d["byHue"][name]["color"], "dark", sd)
    hue["accent"] = "$hue." + d["byToken"]["accent"] if "accent" in d["byToken"] else "$hue.gray"
    hue["interactive"] = "$hue." + d["byToken"]["primary"] if "primary" in d["byToken"] else "$hue.gray"
    hue["neutral"] = "$hue.gray"
    return hue, cats if cats else ["neutral"]

def literal_sections(e):
    r = lambda k: e[k].hex()
    return {
        "border": {"base": r("border")},
        "scrollbar": {"base": r("borderActive")},
        "diff": {
            "text": {"added": r("diffAdded"), "removed": r("diffRemoved"),
                     "context": r("diffContext"), "hunkHeader": r("diffHunkHeader")},
            "background": {"added": r("diffAddedBg"), "removed": r("diffRemovedBg"),
                           "context": r("diffContextBg")},
            "highlight": {"added": r("diffHighlightAdded"),
                          "removed": r("diffHighlightRemoved")},
            "lineNumber": {"text": r("diffLineNumber"),
                           "background": {"added": r("diffAddedLineNumberBg"),
                                          "removed": r("diffRemovedLineNumberBg")}},
        },
        "syntax": {"comment": r("syntaxComment"), "keyword": r("syntaxKeyword"),
                   "function": r("syntaxFunction"), "variable": r("syntaxVariable"),
                   "string": r("syntaxString"), "number": r("syntaxNumber"),
                   "type": r("syntaxType"), "operator": r("syntaxOperator"),
                   "punctuation": r("syntaxPunctuation")},
        "markdown": {"text": r("markdownText"), "heading": r("markdownHeading"),
                     "link": r("markdownLink"), "linkText": r("markdownLinkText"),
                     "code": r("markdownCode"), "blockQuote": r("markdownBlockQuote"),
                     "emphasis": r("markdownEmph"), "strong": r("markdownStrong"),
                     "horizontalRule": r("markdownHorizontalRule"),
                     "listItem": r("markdownListItem"),
                     "listEnumeration": r("markdownListEnumeration"),
                     "image": r("markdownImage"), "imageText": r("markdownImageText"),
                     "codeBlock": r("markdownCodeBlock")},
    }

def rewrite_refs(theme):
    """Replace literal hexes with $hue.<family>.<step> where they match."""
    hue = theme.get("hue")
    if not hue:
        return theme
    cache = {}

    def family(name, stack=()):
        if name in cache:
            return cache[name]
        if name in stack:
            return None
        v = hue.get(name)
        if not v:
            return None
        if not isinstance(v, str):
            cache[name] = v
            return v
        target = v.split(".")[-1] if v.startswith("$hue.") else None
        if not target:
            return None
        resolved = family(target, stack + (name,))
        if resolved:
            cache[name] = resolved
        return resolved

    table = {}

    def add(name, overwrite):
        h = family(name)
        if not h:
            return
        for step in STEPS:
            s = h.get(str(step))
            if not s:
                continue
            if not overwrite and s.lower() in table:
                continue
            table[s.lower()] = "$hue.%s.%s" % (name, step)

    for name in QH:
        add(name, False)
    add("gray", False)
    add("accent", True)
    add("interactive", True)
    add("neutral", True)

    def walk(v):
        if isinstance(v, str):
            return table.get(v.lower(), v)
        if not isinstance(v, dict):
            return v
        return {k: walk(x) for k, x in v.items()}

    return {k: (v if k in ("hue", "categorical") else walk(v)) for k, v in theme.items()}

def theme_tree(e):
    sd = surface_scale(e, "dark")
    hue, cats = hue_map(e, sd)
    out = {
        "hue": hue,
        "categorical": cats,
        "text": {
            "base": "$hue.neutral.100", "muted": "$hue.neutral.200",
            "faint": "$hue.neutral.300",
            "action": {
                "primary": {"base": "$text.base", "$disabled": "$text.faint",
                            "$focused": "$text.base", "$selected": "$hue.interactive.400"},
                "secondary": {"base": "$text.muted", "$hovered": "$text.base",
                              "$focused": "$hue.interactive.200"},
                "destructive": {"base": link_color(e, e["error"]).hex(),
                                "$disabled": "$text.faint"},
            },
            "formfield": {"base": "$text.base", "$hovered": "$hue.interactive.400",
                          "$focused": "$hue.interactive.400",
                          "$pressed": "$hue.interactive.400",
                          "$disabled": "$text.faint", "$selected": "$hue.interactive.400"},
            "feedback": {k: {"base": e[k].hex()} for k in ("error", "warning", "success", "info")},
        },
        "background": {
            "base": "$hue.neutral.900",
            "raised": {"base": "$hue.neutral.700", "high": "$hue.neutral.600",
                       "max": "$hue.neutral.500"},
            "action": {
                "primary": {"base": "transparent", "$hovered": "$hue.neutral.700",
                            "$focused": "$hue.interactive.600", "$selected": "transparent"},
                "secondary": {"base": "transparent"},
                "destructive": {"base": e["error"].hex()},
            },
            "formfield": {"base": "$background.base"},
            "feedback": {k: {"base": "$background.base"} for k in ("error", "warning", "success", "info")},
        },
        **literal_sections(e),
        "@dialog": {"background": {"base": dialog_base(e),
                                   "action": {"primary": {"$hovered": "$background.raised.max"},
                                              "secondary": {"$hovered": "$background.raised.max"}}}},
    }
    return rewrite_refs(out)

def build(pal, accent, bg):
    dark = theme_tree(resolve_v1(v1_theme(pal, "dark"), "dark"))
    base = theme_tree(resolve_v1(v1_theme(pal, "dark"), "light"))
    base.pop("hue", None)
    # The only intentional change: selected option gets the raw palette accent
    # with the background colour as its label.
    for block in (base, dark):
        block["background"]["action"]["primary"]["$focused"] = accent
        block["text"]["action"]["primary"]["$focused"] = bg
    return {"base": base, "dark": dark}

# --------------------------------------------------------------------- main
def read_theme(path):
    """Read themes/<name>/<name>.json into the V1 palette shape."""
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
    special = data.get("special") or {}
    colors = data.get("colors") or {}
    c = [colors.get("color%d" % i) for i in range(16)]
    fg = special.get("foreground") or c[15] or "#ffffff"
    bg = special.get("background") or c[0] or "#000000"
    accent = data.get("opencode_accent") or special.get("accent") or c[4] or fg
    return {"bg": bg, "fg": fg, "c": c, "accent": accent}

def build_json(pal, accent=None):
    if accent is None:
        accent = pal.get("accent") or pal["c"][4] or pal["fg"]
    theme = build(pal, accent, pal["bg"])
    return theme, json.dumps(theme, indent=1) + "\n"

def default_theme_path():
    state = os.path.expanduser("~/.config/theme-system/current-theme")
    try:
        with open(state, encoding="utf-8") as handle:
            name = handle.read().strip()
    except OSError:
        name = ""
    name = name or "osaka-jade"
    return os.path.expanduser("~/.config/themes/%s/%s.json" % (name, name))

# ---------------------------------------------------------------- self-test
def self_test(update=False):
    here = os.path.dirname(os.path.abspath(__file__))
    fixture = os.path.join(here, "tests", "palette-fixture.json")
    golden = os.path.join(here, "tests", "opencode-theme.golden.sha256")

    pal = read_theme(fixture)
    theme, data = build_json(pal)

    for accent in (pal["c"][0], pal["c"][1], pal["accent"], pal["c"][6], pal["c"][15]):
        chosen, _ = build_json(pal, accent)
        for mode in ("base", "dark"):
            selected = chosen[mode]["background"]["action"]["primary"]["$focused"]
            label = chosen[mode]["text"]["action"]["primary"]["$focused"]
            if selected != accent or label != pal["bg"]:
                print(f"FAIL: {mode} accent {accent} override is wrong", file=sys.stderr)
                return 1

    digest = hashlib.sha256(data.encode("utf-8")).hexdigest()
    if update:
        os.makedirs(os.path.dirname(golden), exist_ok=True)
        with open(golden, "w", encoding="utf-8") as f:
            f.write(digest + "\n")
        print(f"updated {golden}: {digest}")
        return 0

    try:
        with open(golden, encoding="utf-8") as f:
            want = f.read().strip()
    except FileNotFoundError:
        print(f"FAIL: missing golden file {golden}", file=sys.stderr)
        return 1

    if digest != want:
        print(f"FAIL: output changed\n  got  {digest}\n  want {want}", file=sys.stderr)
        print("Run with --update-golden only after reviewing the diff.", file=sys.stderr)
        return 1

    print(f"PASS: opencode-theme.py ({digest})")
    return 0

def main():
    if len(sys.argv) > 1 and sys.argv[1] in ("--self-test", "--update-golden"):
        return self_test(update=sys.argv[1] == "--update-golden")

    pal_path = sys.argv[1] if len(sys.argv) > 1 else default_theme_path()
    out_path = sys.argv[2] if len(sys.argv) > 2 else os.path.expanduser("~/.config/opencode/themes/theme-system.json")
    try:
        pal = read_theme(pal_path)
    except (OSError, ValueError) as exc:
        print(f"opencode-theme: {exc}", file=sys.stderr)
        return 2
    _, data = build_json(pal)
    tmp = out_path + ".tmp"
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(data)
    os.replace(tmp, out_path)
    return 0

if __name__ == "__main__":
    sys.exit(main())
