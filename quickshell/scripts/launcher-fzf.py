#!/usr/bin/env python3
"""Fast fzf-powered matcher for Quickshell launcher modes.

Reads compact TSV index files written by launcher-data.py at:
  ~/.cache/quickshell/idx-<mode>.tsv   (columns: index\tscope\tsearch)

Prints a JSON array of matching integer indices in fzf rank order so QML maps
them back onto the already-loaded catalog without duplicating payload data.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys


def cache_dir() -> str:
    home = os.environ.get("HOME", os.path.expanduser("~"))
    base = os.environ.get("XDG_CACHE_HOME", os.path.join(home, ".cache"))
    return os.path.join(base, "quickshell")


def normalize_query(raw: str) -> str:
    # Keep normal fzf operators while ensuring hyphenated terms like "hi-fi"
    # match cleanly against both hyphenated and spaced aliases.
    return re.sub(r"\s+", " ", raw.strip())


def run_fzf(tsv_bytes: bytes, query: str, scheme: str, limit: int) -> list[int]:
    if not tsv_bytes:
        return []

    cmd = [
        "fzf",
        "--filter",
        query,
        "--delimiter",
        "\t",
        "--nth",
        "3..",
        "--scheme",
        scheme,
        "--tiebreak=" + ("chunk,index" if scheme == "default" else "begin,length,index"),
        "--no-multi",
    ]

    try:
        proc = subprocess.run(
            cmd,
            input=tsv_bytes,
            capture_output=True,
            timeout=2,
            check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        return []

    if proc.returncode not in (0, 1):
        return []

    indices: list[int] = []
    for line in proc.stdout.decode("utf-8", errors="ignore").splitlines():
        tab = line.find("\t")
        if tab <= 0:
            continue
        try:
            indices.append(int(line[:tab]))
        except ValueError:
            continue
        if len(indices) >= limit:
            break
    return indices


def main() -> int:
    if len(sys.argv) < 3:
        print("[]")
        return 0

    mode = sys.argv[1].strip()
    query = normalize_query(sys.argv[2])
    scope_filter = sys.argv[3].strip() if len(sys.argv) > 3 else ""
    limit = 100

    allowed_modes = {
        "apps",
        "clipboard",
        "themes",
        "wallpapers",
        "keybinds",
        "windows",
        "symbols",
    }
    if mode not in allowed_modes:
        print("[]")
        return 0

    index_path = os.path.join(cache_dir(), f"idx-{mode}.tsv")
    if not os.path.isfile(index_path):
        print("[]")
        return 0

    try:
        with open(index_path, "rb") as handle:
            raw_bytes = handle.read()
    except OSError:
        print("[]")
        return 0

    if mode == "wallpapers" and scope_filter and scope_filter != "all":
        filtered_lines = []
        target = scope_filter.encode("utf-8")
        for line in raw_bytes.splitlines():
            parts = line.split(b"\t", 2)
            if len(parts) == 3 and parts[1] == target:
                filtered_lines.append(line)
        raw_bytes = b"\n".join(filtered_lines)

    scheme = "path" if mode == "wallpapers" else "default"

    if not query:
        indices = []
        for line in raw_bytes.splitlines()[:limit]:
            tab = line.find(b"\t")
            if tab > 0:
                try:
                    indices.append(int(line[:tab]))
                except ValueError:
                    pass
        print(json.dumps(indices))
        return 0

    hits = run_fzf(raw_bytes, query, scheme, limit)

    # Fallback: if a hyphenated/punctuated query misses literally (e.g. "hi-fi"),
    # retry with punctuation turned into spaces so multi-word aliases still hit.
    if not hits and any(ch in query for ch in "-_/"):
        relaxed = re.sub(r"[-_/]+", " ", query).strip()
        if relaxed and relaxed != query:
            hits = run_fzf(raw_bytes, relaxed, scheme, limit)

    print(json.dumps(hits))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
