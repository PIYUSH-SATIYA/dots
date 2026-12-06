# Package manifests

Cutoff: **2026-12-05**, refreshed **2026-12-06** after `protobuf` and `bear`
were removed.

| File | Contents | Count |
| --- | --- | --- |
| `pacman-explicit.txt` | Explicit packages from the official repos (`pacman -Qqen`) | 200 |
| `aur-foreign.txt` | Explicit foreign/AUR packages (`pacman -Qqem`) | 14 |

These are frozen. They are **not** regenerated automatically, and installing a
new package does not change them. Refresh them only when you deliberately want a
new cutoff. The 2026-12-06 refresh only removed `protobuf` and `bear`; the
foreign set is unchanged.

## Fresh machine

Install the official-repo packages first:

```bash
sudo pacman -S --needed - < packages/pacman-explicit.txt
```

Then bootstrap an AUR helper. `yay` itself is in the foreign list, so it cannot
be installed by `yay` on a blank machine:

```bash
sudo pacman -S --needed base-devel git
git clone https://aur.archlinux.org/yay.git /tmp/yay
(cd /tmp/yay && makepkg -si)
```

Then install the foreign packages:

```bash
yay -S --needed - < packages/aur-foreign.txt
```

`antigravity-ide` is foreign and may not be in the AUR. If `yay` cannot find it,
install it from its upstream source; `pacman -Qi antigravity-ide` shows its
homepage. The manifest alone cannot reproduce packages that were installed from
a downloaded package file.

## Manual refresh (only when unfreezing)

After any `pacman`/`yay` install, if you want the manifests to include it:

```bash
pacman -Qqen | LC_ALL=C sort > packages/pacman-explicit.txt
pacman -Qqem | LC_ALL=C sort > packages/aur-foreign.txt
git add packages/*.txt
git commit -m "chore(packages): refresh manifests"
```

`-Qqen` is "explicit, native repo" and `-Qqem` is "explicit, foreign". Do not use
plain `pacman -Qqe` for both files, because it mixes the two groups.

While the manifests are frozen, there is nothing to run after a normal package
install. They intentionally stay at the 2026-12-05 cutoff.
