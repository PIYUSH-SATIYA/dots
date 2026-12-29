#!/usr/bin/env python3
"""Generate cached JPEG thumbnails and hero previews for launcher wallpapers.

Outputs:
  ~/.cache/quickshell/thumbs/thumb/<key>.jpg  (368x224 cover-cropped)
  ~/.cache/quickshell/thumbs/hero/<key>.jpg   (1120x630 fitted)

The key incorporates realpath, byte size, and mtime so edited or replaced
wallpapers automatically regenerate. Runs safely under an exclusive lockfile so
background refreshes never pile up.
"""

from __future__ import annotations

import concurrent.futures
import fcntl
import glob
import hashlib
import os
import subprocess
import sys

EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}
THUMB_SIZE = "368x224"
HERO_SIZE = "1120x630"


def home() -> str:
    return os.environ.get("HOME", os.path.expanduser("~"))


def cache_root() -> str:
    base = os.environ.get("XDG_CACHE_HOME", os.path.join(home(), ".cache"))
    return os.path.join(base, "quickshell", "thumbs")


def wallpapers_root() -> str:
    return os.path.join(home(), "Pictures", "wallpapers")


def thumb_key(path: str) -> str:
    real = os.path.realpath(path)
    st = os.stat(real)
    payload = f"v1:{real}:{st.st_size}:{int(st.st_mtime)}".encode("utf-8")
    return hashlib.sha1(payload).hexdigest()[:20]


def paths_for_key(key: str) -> tuple[str, str]:
    root = cache_root()
    return (
        os.path.join(root, "thumb", f"{key}.jpg"),
        os.path.join(root, "hero", f"{key}.jpg"),
    )


def build_one(item: tuple[str, str, str]) -> tuple[bool, str]:
    src, thumb_path, hero_path = item
    ok = True
    try:
        if not os.path.isfile(thumb_path):
            tmp = f"{thumb_path}.{os.getpid()}.tmp.jpg"
            proc = subprocess.run(
                [
                    "magick",
                    src,
                    "-auto-orient",
                    "-strip",
                    "-thumbnail",
                    f"{THUMB_SIZE}^",
                    "-gravity",
                    "center",
                    "-extent",
                    THUMB_SIZE,
                    "-quality",
                    "82",
                    tmp,
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=30,
                check=False,
            )
            if proc.returncode == 0 and os.path.isfile(tmp):
                os.replace(tmp, thumb_path)
            else:
                ok = False
                if os.path.exists(tmp):
                    os.unlink(tmp)

        if not os.path.isfile(hero_path):
            tmp = f"{hero_path}.{os.getpid()}.tmp.jpg"
            proc = subprocess.run(
                [
                    "magick",
                    src,
                    "-auto-orient",
                    "-strip",
                    "-resize",
                    f"{HERO_SIZE}>",
                    "-quality",
                    "85",
                    tmp,
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=30,
                check=False,
            )
            if proc.returncode == 0 and os.path.isfile(tmp):
                os.replace(tmp, hero_path)
            else:
                ok = False
                if os.path.exists(tmp):
                    os.unlink(tmp)
    except (OSError, subprocess.TimeoutExpired):
        return False, src

    return ok, src


def discover_wallpapers() -> list[str]:
    root = wallpapers_root()
    if not os.path.isdir(root):
        return []
    found: list[str] = []
    for path in glob.glob(os.path.join(root, "**/*"), recursive=True):
        if os.path.isfile(path) and os.path.splitext(path)[1].lower() in EXTENSIONS:
            found.append(path)
    return sorted(found)


def main() -> int:
    root = cache_root()
    thumb_dir = os.path.join(root, "thumb")
    hero_dir = os.path.join(root, "hero")
    os.makedirs(thumb_dir, exist_ok=True)
    os.makedirs(hero_dir, exist_ok=True)

    lock_path = os.path.join(root, ".build.lock")
    with open(lock_path, "w", encoding="utf-8") as lock_file:
        try:
            fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return 0

        try:
            os.nice(10)
        except OSError:
            pass

        active_keys: set[str] = set()
        todo: list[tuple[str, str, str]] = []

        for path in discover_wallpapers():
            try:
                key = thumb_key(path)
            except OSError:
                continue
            active_keys.add(key)
            t_path, h_path = paths_for_key(key)
            if not (os.path.isfile(t_path) and os.path.isfile(h_path)):
                todo.append((path, t_path, h_path))

        generated = 0
        failed = 0
        if todo:
            with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
                for ok, _src in pool.map(build_one, todo):
                    if ok:
                        generated += 1
                    else:
                        failed += 1

        # Remove stale cache entries for deleted/modified wallpapers.
        removed = 0
        for folder in (thumb_dir, hero_dir):
            for name in os.listdir(folder):
                if name.endswith(".jpg") and not name.endswith(".tmp.jpg"):
                    stem = name[:-4]
                    if stem not in active_keys:
                        try:
                            os.unlink(os.path.join(folder, name))
                            removed += 1
                        except OSError:
                            pass

        if "--quiet" not in sys.argv:
            print(
                f"thumbs: total={len(active_keys)} generated={generated} failed={failed} removed={removed}"
            )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
