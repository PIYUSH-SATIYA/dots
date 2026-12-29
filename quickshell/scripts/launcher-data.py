#!/usr/bin/env python3

import glob
import hashlib
import json
import os
import re
import subprocess
import sys
import unicodedata


SYMBOLS_CACHE_VERSION = "v2"

# Popular colloquial names, slang, shorthand, and alternate spellings that CLDR
# often omits (keyed by emoji character with variation selectors stripped).
EXTRA_ALIASES = {
    "\U0001f64f": "hi-fi hifi high five highfive high-five namaste pranam pls please thank you thanks thx ty tysm bless blessed amen sorry pray prayer folded hands",
    "\U0001f602": "cry laughing laughing crying lol lmao lmfao rofl haha hahaha funny tears joy ded dead",
    "\U0001f923": "rofl lmao lmfao lol haha dying floor rolling laugh funny tears",
    "\U0001f62d": "cry crying sob sobbing bawl sad tears waa upset",
    "\U0001f622": "cry crying sad tear tears upset",
    "\U0001f97a": "puppy eyes pleading please pls cute sad uwu shy beg",
    "\U0001f979": "holding back tears emotional touched proud aww happy sad tears",
    "\U0001f480": "dead rip ded bruh skull skeleton im dead laughing",
    "\U0001f921": "clown fool joker silly idiot dumb",
    "\U0001fae0": "melting awkward embarrassed hot fine",
    "\U0001fae1": "salute respect yes sir aye o7 soldier",
    "\U0001f644": "eye roll eyeroll annoyed bruh whatever sigh",
    "\U0001f60f": "smirk sly flirt sus cheeky",
    "\U0001f914": "thinking hmm wonder think thonk confused",
    "\U0001f928": "suspicious sus eyebrow rock doubt bruh skeptical",
    "\U0001f612": "unamused side eye meh bored annoyed",
    "\U0001f611": "expressionless bruh deadpan blank unimpressed",
    "\U0001f610": "neutral poker face meh blank",
    "\U0001f636": "no mouth speechless silent quiet",
    "\U0001f62c": "awkward grimace cringe yikes oops teeth nervous",
    "\U0001f605": "nervous laugh sweat phew relief awkward oops haha",
    "\U0001f607": "angel innocent halo good saint",
    "\U0001f608": "devil evil naughty mischief horny",
    "\U0001f92c": "cursing angry mad rage furious swearing wtf",
    "\U0001f621": "angry mad rage furious pissed",
    "\U0001f620": "angry mad annoyed upset",
    "\U0001f92f": "mind blown mindblown shocked omg boom explode",
    "\U0001f631": "scream shocked scared omg home alone terrified",
    "\U0001f633": "blush flushed embarrassed shy oops shocked",
    "\U0001f970": "love hearts adore crush cute wholesome",
    "\U0001f60d": "heart eyes love crush in love obsessed",
    "\U0001f929": "star eyes amazed excited wow starstruck",
    "\U0001f60e": "cool sunglasses swag chill boss chad",
    "\U0001f913": "nerd glasses geek actually smart",
    "\U0001f973": "party celebrate birthday bday congrats woohoo",
    "\U0001f634": "sleep sleepy zzz tired snore nap",
    "\U0001f971": "yawn bored tired sleepy",
    "\U0001f927": "sick sneeze cold flu tissue",
    "\U0001f912": "sick fever ill thermometer",
    "\U0001f922": "nauseous gross yuck sick disgusted ew",
    "\U0001f92e": "vomit puke barf gross ew sick",
    "\U0001f600": "smile happy grin cheerful glad joy",
    "\U0001f603": "smile happy grin yay glad",
    "\U0001f604": "smile happy laugh grin glad",
    "\U0001f601": "smile happy grin cheese teeth",
    "\U0001f606": "laugh haha xd squinting happy funny",
    "\U0001f60a": "smile blush happy warm cute wholesome",
    "\U0001f642": "smile slight fine passive aggressive ok",
    "\U0001f643": "upside down sarcastic ironical silly",
    "\U0001f609": "wink flirt cheeky joke",
    "\U0001f618": "kiss love mwah heart",
    "\U0001f60b": "yummy delicious tasty food tongue",
    "\U0001f61b": "tongue silly playful bleh",
    "\U0001f61c": "wink tongue crazy silly playful",
    "\U0001f61d": "tongue squinting silly crazy",
    "\U0001f92a": "crazy goofy silly unhinged",
    "\U0001f92b": "shush quiet secret shh",
    "\U0001f910": "zipper mouth quiet secret silent",
    "\U0001fae3": "peeking shy nervous scared",
    "\U0001f61e": "sad disappointed down upset",
    "\U0001f614": "sad pensive sorry down tired",
    "\U0001f61f": "worried nervous concerned anxious",
    "\U0001f62e": "surprised wow gasp omg shocked",
    "\U0001f632": "shocked astonished omg wow surprised",
    "\U0001f62f": "hushed shocked surprised omg",
    "\U0001f625": "relieved sad sweat phew disappointed",
    "\U0001f613": "sweat nervous stress tired",
    "\U0001f624": "triumph huff steam angry proud",
    "\U0001fae6": "biting lip nervous flirt shy",
    "\U0001fae2": "open eyes hand over mouth gasp shocked omg",
    "\U0001faf6": "heart hands love thanks appreciate cute",
    "\U0001f44d": "thumbs up like yes ok okay good nice approve cool",
    "\U0001f44e": "thumbs down dislike no bad boo",
    "\U0001f44f": "clap applause bravo congrats slow clap",
    "\U0001f64c": "praise yay hooray celebrate hands up hallelujah hi-fi high five",
    "\U0001f91d": "handshake deal agree partner welcome hi meet",
    "\U0001f44b": "wave hi hello hey bye goodbye",
    "\u270c": "peace victory hi bye two deuces",
    "\U0001f91e": "fingers crossed luck good luck hope wish promise",
    "\U0001faf0": "finger heart korean heart love money snap",
    "\U0001f90c": "italian chefs kiss perfection pinched",
    "\U0001f44c": "ok okay nice perfect gotcha",
    "\U0001f525": "fire lit hot flame banger sick awesome",
    "\U0001f4af": "100 hundred perfect facts true keep it real fr",
    "\u2728": "sparkles stars magic shiny clean new",
    "\u2764": "heart love red heart like",
    "\U0001f494": "broken heart heartbreak sad rip",
    "\U0001f440": "eyes look looking sus tea watching spy",
    "\U0001f9e0": "brain smart big brain think mind",
    "\U0001f4aa": "muscle strong flex gym workout bicep power",
    "\U0001f389": "party confetti tada celebrate congrats birthday",
    "\u2705": "check done yes tick verified pass ok",
    "\u274c": "cross no wrong x cancel error fail",
    "\u26a0": "warning alert caution danger warn",
    "\U0001f680": "rocket launch ship fast moon deploy",
    "\U0001f4a1": "idea lightbulb tip bright think",
    "\U0001f4cc": "pin save bookmark important note",
    "\U0001f4ce": "paperclip attach attachment file",
    "\U0001f4dd": "note write memo edit doc",
    "\u23f3": "hourglass wait loading time pending",
    "\U0001f410": "goat greatest legend",
    "\u2615": "coffee chai tea cafe morning",
    "\U0001f375": "tea chai matcha green tea",
    "\U0001f355": "pizza food",
    "\U0001f354": "burger food",
}


def home():
    return os.environ.get("HOME", os.path.expanduser("~"))


def cache_dir():
    base = os.environ.get("XDG_CACHE_HOME", os.path.join(home(), ".cache"))
    return os.path.join(base, "quickshell")


def write_text_atomic(path, content):
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        tmp = f"{path}.{os.getpid()}.tmp"
        with open(tmp, "w", encoding="utf-8") as handle:
            handle.write(content)
        os.replace(tmp, path)
    except OSError:
        pass


def clean_tsv_field(value):
    return re.sub(r"[\t\r\n]+", " ", str(value or "")).strip()


def write_mode_index(mode, items):
    lines = []
    for index, item in enumerate(items):
        scope = clean_tsv_field(item.get("theme", "")) if mode == "wallpapers" else ""
        search = clean_tsv_field(item.get("search") or item.get("name") or "").lower()
        lines.append(f"{index}\t{scope}\t{search}")
    write_text_atomic(os.path.join(cache_dir(), f"idx-{mode}.tsv"), "\n".join(lines))


def thumb_key(path):
    real = os.path.realpath(path)
    st = os.stat(real)
    payload = f"v1:{real}:{st.st_size}:{int(st.st_mtime)}".encode("utf-8")
    return hashlib.sha1(payload).hexdigest()[:20]


def cached_image_paths(path):
    if not path or not os.path.isfile(path):
        return "", "", True
    try:
        key = thumb_key(path)
    except OSError:
        return path, path, True

    root = os.path.join(cache_dir(), "thumbs")
    t_path = os.path.join(root, "thumb", f"{key}.jpg")
    h_path = os.path.join(root, "hero", f"{key}.jpg")
    missing = not (os.path.isfile(t_path) and os.path.isfile(h_path))
    return (t_path if os.path.isfile(t_path) else path), (h_path if os.path.isfile(h_path) else path), missing


def trigger_thumb_build():
    script = os.path.join(home(), ".config/quickshell/scripts/launcher-thumbs.py")
    if not os.path.isfile(script):
        return
    try:
        subprocess.Popen(
            ["python3", script, "--quiet"],
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError:
        pass


def run(command, timeout=5):
    try:
        return subprocess.run(
            command,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None


def clean_exec(value):
    value = value.replace("%%", "\0")
    value = re.sub(r"%[fFuUdDnNickvm]", "", value)
    return value.replace("\0", "%").strip()


def read_desktop(path):
    data = {}
    section = ""

    try:
        with open(path, encoding="utf-8") as handle:
            for raw in handle:
                line = raw.rstrip("\n")
                if not line or line.startswith("#"):
                    continue
                if line.startswith("[") and line.endswith("]"):
                    section = line[1:-1]
                    continue
                if section != "Desktop Entry" or "=" not in line:
                    continue
                key, value = line.split("=", 1)
                if key not in data:
                    data[key] = value
    except OSError:
        return None

    return data


def applications():
    paths = []
    data_home = os.environ.get("XDG_DATA_HOME", os.path.join(home(), ".local/share"))
    data_dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")

    paths.append(os.path.join(data_home, "applications"))
    paths.append(os.path.join(home(), ".local/share/flatpak/exports/share/applications"))
    paths.append("/var/lib/flatpak/exports/share/applications")

    for entry in data_dirs:
        if entry:
            paths.append(os.path.join(entry, "applications"))

    seen = set()
    items = []

    for directory in paths:
        for path in sorted(glob.glob(os.path.join(directory, "**/*.desktop"), recursive=True)):
            identifier = os.path.relpath(path, directory)

            if identifier in seen:
                continue

            seen.add(identifier)
            data = read_desktop(path)

            if not data or data.get("Type", "Application") != "Application":
                continue
            if data.get("NoDisplay", "false").lower() == "true":
                continue
            if data.get("Hidden", "false").lower() == "true":
                continue

            name = data.get("Name", "").strip()

            if not name:
                continue

            comment = data.get("Comment", "").strip()
            exec_value = clean_exec(data.get("Exec", ""))
            categories = data.get("Categories", "").replace(";", " ")
            icon = data.get("Icon", "application-x-executable").strip() or "application-x-executable"

            items.append({
                "kind": "app",
                "name": name,
                "subtitle": comment or exec_value,
                "icon": icon,
                "desktop": path,
                "exec": exec_value,
                "terminal": data.get("Terminal", "false").lower() == "true",
                "action": "app",
                "search": " ".join([name, comment, exec_value, categories]),
            })

    items.sort(key=lambda item: item["name"].lower())
    return items


def clipboard_limit():
    path = os.path.join(home(), ".config/cliphist/config")
    fallback = 200

    try:
        with open(path, encoding="utf-8") as handle:
            for raw in handle:
                parts = raw.split()
                if len(parts) >= 2 and parts[0] == "max-items":
                    return max(1, int(parts[1]))
    except (OSError, ValueError):
        pass

    return fallback


def clipboard():
    result = run(["cliphist", "list"])

    if not result or result.returncode != 0:
        return []

    image_extensions = {"png", "jpg", "jpeg", "webp", "gif", "bmp"}
    items = []

    for line in result.stdout.splitlines()[:clipboard_limit()]:
        if "\t" not in line:
            continue

        identifier, preview = line.split("\t", 1)
        preview = preview.replace("\n", " ").strip()
        binary = preview.startswith("[[ binary data")
        image_ext = ""
        dimensions = ""

        if binary:
            for token in preview[2:-2].split():
                lowered = token.lower()

                if lowered in image_extensions:
                    image_ext = lowered
                elif re.fullmatch(r"\d+x\d+", token):
                    dimensions = token

        if image_ext:
            name = "Image " + dimensions if dimensions else "Image"
        elif binary:
            name = preview[:160] or "(binary clipboard entry)"
        else:
            name = preview[:160] or "(empty clipboard entry)"

        items.append({
            "kind": "clipboard",
            "name": name,
            "subtitle": "",
            "preview": "" if binary else preview[:4000],
            "binary": binary,
            "image": bool(image_ext),
            "imageExt": image_ext,
            "dimensions": dimensions,
            "icon": "",
            "action": "clipboard",
            "arg": identifier,
            "search": name + " " + preview,
        })

    return items


def current_theme():
    path = os.path.join(home(), ".config/theme-system/current-theme")

    try:
        with open(path, encoding="utf-8") as handle:
            return handle.read().strip()
    except OSError:
        return ""


def current_wallpaper():
    path = os.path.join(home(), ".config/theme-system/current-wallpaper")

    try:
        with open(path, encoding="utf-8") as handle:
            return handle.read().strip()
    except OSError:
        return ""


def theme_preview(name, wallpaper=""):
    root = os.path.join(home(), "Pictures/wallpapers", name)
    extensions = {".jpg", ".jpeg", ".png", ".webp"}

    if wallpaper and os.path.isfile(wallpaper):
        try:
            if os.path.commonpath([os.path.realpath(wallpaper), os.path.realpath(root)]) == os.path.realpath(root):
                return wallpaper
        except ValueError:
            pass

    candidates = [
        path for path in glob.glob(os.path.join(root, "*"))
        if os.path.isfile(path) and os.path.splitext(path)[1].lower() in extensions
    ]
    return sorted(candidates, key=str.lower)[0] if candidates else ""


def themes():
    entries = {}
    pattern = os.path.join(home(), ".config/themes/*/*.json")
    active_theme = current_theme()
    active_wallpaper = current_wallpaper()
    any_missing = False

    for path in glob.glob(pattern):
        name = os.path.basename(os.path.dirname(path))
        pretty = name.replace("-", " ").replace("_", " ").title()
        raw_preview = theme_preview(name, active_wallpaper if name == active_theme else "")
        thumb_path, hero_path, missing = cached_image_paths(raw_preview) if raw_preview else ("", "", False)
        if missing:
            any_missing = True
        entries[name] = {
            "kind": "theme",
            "name": pretty,
            "subtitle": "",
            "icon": "",
            "preview": hero_path,
            "thumb": thumb_path,
            "current": name == active_theme,
            "action": "theme",
            "arg": name,
            "search": name + " " + pretty,
        }

    if any_missing:
        trigger_thumb_build()

    return [entries[name] for name in sorted(entries, key=str.lower)]


def wallpapers():
    root = os.path.join(home(), "Pictures/wallpapers")
    extensions = {".jpg", ".jpeg", ".png", ".webp"}

    if not os.path.isdir(root):
        return []

    items = []
    any_missing = False

    for path in glob.glob(os.path.join(root, "**/*"), recursive=True):
        if not os.path.isfile(path):
            continue
        if os.path.splitext(path)[1].lower() not in extensions:
            continue

        relative = os.path.relpath(path, root)
        parent = os.path.dirname(relative)
        theme = parent.split(os.sep)[0] if parent else ""
        thumb_path, hero_path, missing = cached_image_paths(path)
        if missing:
            any_missing = True

        items.append({
            "kind": "wallpaper",
            "name": os.path.splitext(os.path.basename(path))[0],
            "subtitle": theme,
            "theme": theme,
            "icon": "",
            "thumb": thumb_path,
            "preview": hero_path,
            "action": "wallpaper",
            "arg": path,
            "search": relative,
        })

    if any_missing:
        trigger_thumb_build()

    items.sort(key=lambda item: (item["theme"].lower(), item["name"].lower()))
    return items


def windows():
    result = run(["hyprctl", "clients", "-j"], timeout=3)

    if not result or result.returncode != 0:
        return []

    try:
        clients = json.loads(result.stdout)
    except json.JSONDecodeError:
        return []

    items = []

    for client in clients:
        if not client.get("mapped", True):
            continue

        address = client.get("address", "")
        title = client.get("title", "").strip()
        class_name = client.get("class", "").strip()
        initial_class = client.get("initialClass", "").strip()
        workspace = client.get("workspace", {})
        workspace_name = workspace.get("name", "") if isinstance(workspace, dict) else ""
        name = title or class_name or initial_class

        if not address or not name:
            continue

        subtitle = class_name or initial_class or "Window"
        if workspace_name:
            subtitle = subtitle + " · " + str(workspace_name)

        items.append({
            "kind": "window",
            "name": name,
            "subtitle": subtitle,
            "icon": "preferences-system-windows",
            "action": "window",
            "arg": address,
            "search": " ".join([name, class_name, initial_class, str(workspace_name)]),
        })

    items.sort(key=lambda item: item["name"].lower())
    return items


def keybinds():
    result = run(["hyprctl", "binds", "-j"], timeout=3)

    if not result or result.returncode != 0:
        return []

    try:
        binds = json.loads(result.stdout)
    except json.JSONDecodeError:
        return []

    modifiers = [
        (1, "SHIFT"),
        (4, "CTRL"),
        (8, "ALT"),
        (64, "SUPER"),
    ]

    items = []

    for bind in binds:
        key = bind.get("key", "")
        description = bind.get("description", "") or "No description"
        dispatcher = bind.get("dispatcher", "")
        argument = bind.get("arg", "")
        mask = int(bind.get("modmask", 0) or 0)
        parts = [name for bit, name in modifiers if mask & bit]
        parts.append(key)
        combo = " + ".join(part for part in parts if part)
        search = " ".join([combo, description, dispatcher, argument])

        items.append({
            "kind": "keybind",
            "name": combo,
            "subtitle": description + " → " + dispatcher,
            "icon": "preferences-desktop-keyboard",
            "action": "copy",
            "arg": combo + "  " + description,
            "search": search,
        })

    items.sort(key=lambda item: item["name"].lower())
    return items


def strip_skin_tones(codes):
    # Strip Fitzpatrick skin-tone modifiers so emojis appear in their clean
    # neutral default form rather than GTK4's placeholder light skin tone.
    return [c for c in codes if c != 0 and not (0x1F3FB <= c <= 0x1F3FF)]


def base_glyph_key(glyph):
    return "".join(ch for ch in glyph if ch != "\ufe0f" and ch != "\ufe0e")


def gtk_stat_stamp():
    for candidate in ("/usr/lib/libgtk-4.so.1", "/usr/lib64/libgtk-4.so.1"):
        try:
            real = os.path.realpath(candidate)
            st = os.stat(real)
            return f"{SYMBOLS_CACHE_VERSION}:{real}:{st.st_size}:{int(st.st_mtime)}"
        except OSError:
            continue
    return f"{SYMBOLS_CACHE_VERSION}:nogtk"


def load_gtk_emojis():
    try:
        import gi
        gi.require_version("Gtk", "4.0")
        from gi.repository import Gio, GLib, Gtk  # noqa: F401
    except Exception:
        return []

    try:
        blob = Gio.resources_lookup_data(
            "/org/gtk/libgtk/emoji/en.data",
            Gio.ResourceLookupFlags.NONE,
        )
        variant = GLib.Variant.new_from_bytes(
            GLib.VariantType("a(aussasasu)"),
            blob,
            True,
        )
    except Exception:
        return []

    entries = []
    seen = set()
    for i in range(variant.n_children()):
        row = variant.get_child_value(i)
        codes = strip_skin_tones(row.get_child_value(0).unpack())
        if not codes:
            continue
        glyph = "".join(chr(c) for c in codes)
        key = base_glyph_key(glyph)
        if not key or key in seen:
            continue
        seen.add(key)

        name = row.get_child_value(1).unpack().strip()
        kw1 = row.get_child_value(3).unpack() or []
        kw2 = row.get_child_value(4).unpack() or []
        keywords = []
        kw_seen = set()
        for raw_kw in list(kw1) + list(kw2):
            if not raw_kw:
                continue
            token = raw_kw.strip().lower()
            if token and token not in kw_seen:
                kw_seen.add(token)
                keywords.append(token)

        aliases = EXTRA_ALIASES.get(key, "")
        # Put name first, then popular aliases, then CLDR keywords so fzf ranks
        # popular names and direct matches right at the top.
        search_parts = [name]
        if aliases:
            search_parts.append(aliases)
        if keywords:
            search_parts.append(" ".join(keywords))

        display_tags = []
        if aliases:
            for word in aliases.split():
                if word not in display_tags and len(word) >= 2:
                    display_tags.append(word)
                if len(display_tags) >= 5:
                    break
        for word in keywords:
            if word not in display_tags:
                display_tags.append(word)
            if len(display_tags) >= 5:
                break

        subtitle = " · ".join(display_tags) if display_tags else name
        entries.append({
            "kind": "symbol",
            "name": name.title(),
            "subtitle": subtitle,
            "icon": "",
            "glyph": glyph,
            "isEmoji": True,
            "action": "copy",
            "arg": glyph,
            "search": " ".join(search_parts),
        })

    return entries


def symbols():
    stamp = gtk_stat_stamp()
    cache_path = os.path.join(cache_dir(), "symbols-catalog.json")

    try:
        with open(cache_path, encoding="utf-8") as handle:
            cached = json.load(handle)
        if isinstance(cached, dict) and cached.get("stamp") == stamp and isinstance(cached.get("items"), list):
            return cached["items"]
    except (OSError, json.JSONDecodeError):
        pass

    items = load_gtk_emojis()
    seen = {base_glyph_key(item["glyph"]) for item in items}

    ranges = [
        (0x1F300, 0x1FAFF),
        (0x1F000, 0x1F0FF),
        (0x2600, 0x27BF),
    ]
    extras = []
    for start, end in ranges:
        for codepoint in range(start, end + 1):
            character = chr(codepoint)
            key = base_glyph_key(character)
            if key in seen:
                continue

            try:
                name = unicodedata.name(character)
            except ValueError:
                continue

            if not name:
                continue

            seen.add(key)
            aliases = EXTRA_ALIASES.get(key, "")
            search = " ".join(part for part in [name, aliases] if part)
            extras.append({
                "kind": "symbol",
                "name": name.title(),
                "subtitle": "U+%04X" % codepoint,
                "icon": "",
                "glyph": character,
                "isEmoji": False,
                "action": "copy",
                "arg": character,
                "search": search,
            })

    extras.sort(key=lambda item: item["name"].lower())
    items.extend(extras)

    write_text_atomic(cache_path, json.dumps({"stamp": stamp, "items": items}, ensure_ascii=False))
    return items


def fzf_rank_lines(lines, query):
    if not lines or not query.strip():
        return lines
    try:
        proc = subprocess.run(
            [
                "fzf",
                "--filter",
                query.strip(),
                "--scheme",
                "path",
                "--tiebreak=begin,length,index",
            ],
            input="\n".join(lines).encode("utf-8"),
            capture_output=True,
            timeout=2,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return lines
    if proc.returncode not in (0, 1):
        return []
    return [line for line in proc.stdout.decode("utf-8", errors="ignore").splitlines() if line]


def files(query):
    if not query.strip():
        return []

    tokens = [tok for tok in query.strip().split() if tok]
    primary_token = max(tokens, key=len) if tokens else query.strip()

    result = run([
        "fd",
        "--type", "f",
        "--hidden",
        "--follow",
        "--exclude", ".git",
        "--exclude", "node_modules",
        "--exclude", ".cache",
        "--max-results", "300",
        "--absolute-path",
        "--color", "never",
        "--",
        primary_token,
        home(),
    ], timeout=4)

    candidates = []
    if result and result.returncode in (0, 1):
        candidates = [path for path in result.stdout.splitlines() if path]

    ranked = fzf_rank_lines(candidates, query)[:40]

    items = []
    for path in ranked:
        items.append({
            "kind": "file",
            "name": os.path.basename(path),
            "subtitle": path,
            "icon": "text-x-generic",
            "action": "file",
            "arg": path,
            "search": path,
        })

    return items


def calculate(query):
    if not query.strip():
        return []

    result = run(["qalc", "-t", query], timeout=3)

    if not result or result.returncode != 0:
        return []

    value = " ".join(result.stdout.strip().splitlines()).strip()

    if not value:
        return []

    return [{
        "kind": "calc",
        "name": value,
        "subtitle": "Calculator",
        "icon": "accessories-calculator",
        "action": "copy",
        "arg": value,
        "search": query,
    }]


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "all"

    if mode == "apps":
        data = applications()
        write_mode_index("apps", data)
    elif mode == "clipboard":
        data = clipboard()
        write_mode_index("clipboard", data)
    elif mode == "themes":
        data = themes()
        write_mode_index("themes", data)
    elif mode == "wallpapers":
        data = wallpapers()
        write_mode_index("wallpapers", data)
    elif mode == "keybinds":
        data = keybinds()
        write_mode_index("keybinds", data)
    elif mode == "windows":
        data = windows()
        write_mode_index("windows", data)
    elif mode == "symbols":
        data = symbols()
        write_mode_index("symbols", data)
    elif mode == "files":
        data = files(sys.argv[2] if len(sys.argv) > 2 else "")
    elif mode == "calc":
        data = calculate(sys.argv[2] if len(sys.argv) > 2 else "")
    elif mode == "all":
        data = {
            "apps": applications(),
            "clipboard": clipboard(),
            "themes": themes(),
            "wallpapers": wallpapers(),
            "wallpaperTheme": current_theme(),
            "keybinds": keybinds(),
            "windows": windows(),
            "symbols": symbols(),
        }
        for key in ("apps", "clipboard", "themes", "wallpapers", "keybinds", "windows", "symbols"):
            write_mode_index(key, data[key])
    else:
        print(json.dumps([]))
        return

    print(json.dumps(data, ensure_ascii=False))


if __name__ == "__main__":
    main()
