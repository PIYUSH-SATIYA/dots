# Package manifests

These manifests are the live desired-state list of **explicitly installed**
packages for this Arch + Hyprland setup:

| File | Contents |
| --- | --- |
| `pacman-explicit.txt` | Explicit packages from official repos (`pacman -Qqen`) |
| `aur-foreign.txt` | Explicit foreign/AUR packages (`pacman -Qqem`) |

Dependencies are intentionally **not** listed. Pacman resolves them when
installing from these manifests on a fresh machine, which preserves the
distinction between “I chose this package” and “this was pulled in as a
dependency.”

Manifests are managed by `packages/pkg` (linked to `~/.local/bin/pkg` by
`bootstrap.sh`). `pkg add`, `pkg try`, `pkg keep`, `pkg asdep`, and `pkg rm`
refresh the manifests automatically after successful operations. `pkg check`
shows drift; `pkg sync` reconciles both files atomically.

## Commands

```bash
pkg -h                    # full help, options, safety notes, TUI keybindings

pkg add <pkg>...          # install permanently (repo via pacman, AUR via yay)
pkg try [--days N] [--note TEXT] <pkg>...
                          # temporary experiment: marked as a dependency,
                          # excluded from manifests, logged with review date
pkg keep <pkg>...         # adopt experiment: mark explicit, remove log entry
pkg asdep <pkg>...        # mark as dependency / cleanup candidate
pkg rm [-y] <pkg>...      # preview closure, confirm, pacman -Rns, sync
pkg sync                  # reconcile manifests with live explicit sets
pkg check                 # show drift (exit 1 if any)
pkg expire                # list experiments whose review date is due
pkg note <pkg> <text...>  # add/update note on an experiment entry
pkg tui [mode]            # fzf audit/cleanup interface
```

### Experiments

`pkg try` installs the target package, then marks it as an implicit dependency
with `pacman -D --asdeps`. That keeps it out of `pacman -Qqe` and the manifests.
It also writes an entry to `~/.local/state/pkg/experiments.tsv`:

```tsv
# installed_at	review_after	package	note
2026-12-24	2027-01-07	example-tool	trying OCR thing
```

`pkg keep` flips the package to explicit and removes its experiment entry.
`pkg rm` removes the package and prunes log entries for packages no longer
installed. `pkg try` refuses to demote a package that is already explicitly
installed; use `pkg asdep` if you intentionally want to do that.

### Safety

- `pkg rm` previews with `pacman -Rsp --print` and aborts if pacman reports a
  broken dependency. It never uses `-Rc` (cascade) or `-Rss` (which can remove
  explicitly installed dependencies).
- `pkg rm` warns when a target is listed as `Optional For` another installed
  package; pacman does not enforce optional dependencies.
- `-Rns` removes modified config files instead of saving `.pacsave` backups.
  Run `pacman -Qi <pkg>` first if you need to preserve custom configuration.
- Core/session packages (base, kernel, systemd, Hyprland, portal, network,
  audio, etc.) are protected from `rm`, `try`, and `asdep`.
- Manifests track package names, not pinned versions or AUR build recipes.
  This is simple replayable state, not a Nix-like reproducible build system.

## TUI

Run `pkg tui` or use the Hyprland keybind `SUPER + CTRL + P`, which opens
`floating_pkg_tui` (floating Kitty window; rule in `hypr/windowrules.lua`, bind
in `hypr/binds/apps.lua`).

Modes: `explicit` (default), `orphans` (`pacman -Qdtq` / `-Qdttq`), `experiments`,
and `drift`.

Layout: a compact package-name list on top, search below the list, the
selected package’s details below the search line, and a one-line shortcut strip
along the bottom. Details show a concise
`pacman -Qi` summary (version, source, reason, description, size, install date,
dependencies, required-by, optional-for), experiment log status, reverse
dependencies when relevant, removal preview, and manifest entry.

Run `pkg tui -h` or press `Alt-h` inside the TUI to show these keybindings:

| Key | Action |
| --- | --- |
| `Enter` | Print selected package names and exit |
| `Alt-r` | Remove selected package(s) (preview + confirmation) |
| `Alt-d` | Mark selected package(s) as dependency |
| `Alt-k` | Keep/adopt selected package(s) as explicit |
| `Alt-n` | Add/edit experiment note for highlighted package |
| `Alt-s` | Sync manifests with live explicit package sets |
| `Alt-h` | Show TUI help/keybindings |
| `Ctrl-r` | Refresh the current list |
| `Alt-1..4` | Switch modes: explicit / orphans / experiments / drift |
| `Esc` | Quit TUI |

## Fresh machine

`./bootstrap.sh` installs the repo packages first, bootstraps `yay` (the
foreign list includes `yay`), installs the foreign packages, and links
`packages/pkg` to `~/.local/bin/pkg`.

Install official-repo packages:

```bash
sudo pacman -S --needed - < packages/pacman-explicit.txt
```

Bootstrap `yay` on a blank machine (it cannot install itself from AUR):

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

To check or reconcile the current machine at any time:

```bash
pkg check
pkg sync
```
