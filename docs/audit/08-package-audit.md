# 08 — Package audit

Status: **evidence collected and classified on 2026-12-05; decisions updated
and executed 2026-12-06.** The agent removed no pacman package: this session
has no passwordless `sudo`. You ran the approved `pacman -Rns` commands
yourself on 2026-12-06, after removing `protobuf` and `bear`, so the manifests
are now **194 repo + 12 foreign = 206 explicit packages**. Packet Tracer user
data was backed up and removed. Audit branch: `agent/package-audit`, based on
`master` (`ade7660`).

Update 2026-12-07: the Quickshell power menu replaced `wlogout`, and the
package plus its orphaned dependencies were removed the same day. The
manifests were regenerated to 194 repo + 12 foreign = 206 explicit packages
after adding `newsboat` (config tracked in `newsboat/`), and `comm` against
`pacman -Qqen`/`pacman -Qqm` is empty.

Scope: the 216 explicit packages on this machine (202 repository + 14 foreign).
Transitive dependencies were followed only far enough to size and verify each
removal set.

## Method

Evidence was collected, not assumed:

- `pacman -Qqe`, `pacman -Qqem`, `pacman -Qi`, `pacman -Ql`;
- reverse dependencies from `Required By` / `Optional For` and `pactree -r`;
- read-only removal dry runs with `pacman -Rs --print` (never `-R` without
  `--print`), which also proves that no kept package requires a removal target;
- installed size and install reason from the local database;
- binaries from `pacman -Ql`, matched against a config corpus: `hypr/`,
  `quickshell/`, `theme-system/`, `bash/`, `kitty/`, `zathura/`, `systemd/`,
  `xdg-desktop-portal/`, `nvim/`, `mimeapps.list`, `chromium-flags.conf`,
  `starship.toml`, `~/.bashrc`, `~/.bash_profile`, `~/.gitconfig`;
- `~/.bash_history`, running processes (`ps -eo comm=`), `.desktop` `Exec=`
  lines, app-data mtimes, and `~/.local/share/recently-used.xbel` counts.

Rules and limits:

- A config mention is evidence of a reference, not proof of regular use.
- History is only `~/.bash_history`; zsh/fish histories are absent.
- AppImage-bundled libraries are invisible to `pacman -Qi`, so dependency
  checks are about pacman packages only.
- The audit itself (`docs/audit/`) and the frozen manifests (`packages/`) were
  excluded from the config corpus; otherwise every package would self-match.
- "No evidence" means **review**, not delete. Sizes are pacman's installed-size
  figures; recursive removal sizes include the dependencies pacman would drop.

## Manifest reconciliation

| Check | Result |
| --- | --- |
| `pacman -Qqe` (explicit) | 216 |
| `pacman -Qqem` (foreign explicit) | 14 — exactly `packages/aur-foreign.txt` |
| repository explicit (216 − 14) | 202 — exactly `packages/pacman-explicit.txt` |
| `pacman -Qqm` (all foreign, including dependency-reason) | 15 |

Two corrections to the earlier working notes:

1. The README said **203** repository packages. The actual split is **202
   repository + 14 foreign = 216 explicit**. The manifest files are correct.
2. `yay-debug` is **not** manifest drift. It is foreign but installed as a
   *dependency* (`pacman -Qi yay-debug` → `Install Reason: Installed as a
   dependency`), so it does not belong in `aur-foreign.txt` (which tracks
   explicit foreign packages). It is a 23.18 MiB orphan and belongs in the
   removal list instead.

There is no repo→foreign drift. The audit can proceed from the frozen
manifests as-is.

## Summary

| Verdict | Explicit packages | Installed size |
| --- | ---: | ---: |
| Keep | 152 | 4.40 GiB |
| Review — your decision | 15 | 1.93 GiB |
| Remove candidate | 49 | 97 MiB *(0.32 GiB recursive)* |
| **Total explicit** | **216** | **6.42 GiB** |

The remove set also contains four non-explicit packages (`simde`, `uthash`,
`yay-debug`, and `appstream`), because pacman's recursive removal would drop
them with their owners.

Recursive removal footprints (from `pacman -Rs --print`):

| Group | Targets | Explicit | Packages removed | Size |
| --- | ---: | ---: | ---: | ---: |
| A. True orphans | 3 | 0 | 3 | 31.3 MiB |
| B. X11-only tools | 39 | 39 | 47 | 61.8 MiB |
| C. Qt5 stack | 2 | 2 | 6 | 109.5 MiB |
| D. Unused tools | 9 | 8 | 28 | 121.8 MiB |
| **Total** | **53** | **49** | **84** | **324.4 MiB** |

The sets are disjoint, so the totals add up. Keeping everything in **Review**
costs nothing today; removing it would recover about **1.93 GiB**.

## Approved decisions (2026-12-05, updated 2026-12-06)

Your decisions, recorded so the document matches what will actually be applied.
The classification above is unchanged; this section is the policy.

| Group | Decision |
| --- | --- |
| A. True orphans (`simde`, `uthash`, `yay-debug`) | **removed 2026-12-06** |
| B. X11-only tools | **keep** |
| Packet Tracer (package + user data) | **removed 2026-12-06** |
| `inetutils`, `gum`, `hyprsunset`, `tumbler`, `ffmpegthumbnailer` | **removed 2026-12-06** |
| `android-file-transfer` | **keep** |
| `libva-intel-driver` | **keep** (decided 2026-12-06; legacy i965, 7.8 MiB) |
| `libvips`, `appstream` | **removed 2026-12-06** |
| `visual-studio-code-bin` | **keep** |
| `wireshark-cli` | **removed 2026-12-06** |
| `nodejs`, `npm`, `fnm` | **keep** |
| `meson` | **keep** (decided 2026-12-06) |
| `protobuf`, `bear` | **removed by you on 2026-12-06** (23.4 MiB) |
| `wlogout` | **removed 2026-12-07** after `quickshell/power/PowerMenu.qml` replaced it; the 13 orphaned dependencies were removed with it |
| Tiny fun tools (`asciiquarium`, `cmatrix`, `cowsay`, `stress`) | **keep** |

Approved footprint: **30 packages, 621.1 MiB recursive** (12 explicit targets
plus their dependencies). You ran these on 2026-12-06; they are kept here as the
record of what was applied:

```bash
sudo pacman -Rns simde uthash yay-debug
sudo pacman -Rns packettracer
sudo pacman -Rns inetutils gum hyprsunset
sudo pacman -Rns tumbler ffmpegthumbnailer
sudo pacman -Rns libvips appstream
sudo pacman -Rns wireshark-cli
```

Packet Tracer user data was archived to
`/tmp/opencode/packettracer-backup-20261205.tar.gz` and removed:
`~/pt`, `~/.packettracer`, `~/.local/.packettracer`, the cache dir, the two
`CiscoPacketTracer*.desktop` entries, and the three `Cisco_Packet_Tracer` icons.
The tarball lived in `/tmp` and was cleared on the next reboot; the Packet
Tracer package itself was removed on 2026-12-06, so the data is gone.
The 1.5 GiB build directory `~/Desktop/netlab/packettracer/` (a git repo with
the PKGBUILD and installers) was **left intact**; delete it yourself if you no
longer need the build.

`protobuf` is Google's Protocol Buffers: a binary serialization format plus the
`protoc` compiler, used for gRPC and structured config. You removed it on
2026-12-06; reinstall with `sudo pacman -S protobuf` if a gRPC/protobuf project
needs it. `bear` (removed the same day) generates `compile_commands.json` for
Makefile-based projects; reinstall it if clangd needs one.

The manifests were regenerated on 2026-12-07 after `wlogout` was removed and
`newsboat` was added: **194 repo + 12 foreign = 206 explicit packages**. To
refresh them again later:

```bash
pacman -Qqen | LC_ALL=C sort > packages/pacman-explicit.txt
pacman -Qqem | LC_ALL=C sort > packages/aur-foreign.txt
```

Then run the verification block at the end of this document.

## A. True orphans

| Package | Size | Why |
| --- | ---: | --- |
| `simde` | 7.95 MiB | Header-only build dependency; nothing installed links it. |
| `uthash` | 0.18 MiB | Header-only build dependency; nothing installed links it. |
| `yay-debug` | 23.18 MiB | Detached debug symbols for `yay`; foreign, dependency-reason, no owner. |

Verified with `pacman -Qdt` (lists exactly these three) and `pacman -Rns
--print`.

```bash
sudo pacman -Rns simde uthash yay-debug
```

## B. X11-only tools (39 explicit → 47 packages, 61.8 MiB)

This is a Wayland-only session. `hyprland` needs `xorg-xwayland` and
`xorg-xwayland` needs `xorg-server-common`; **both stay**. What is removed is the
X server and the X11 client/debug/font toolset that nothing in the session
invokes. `pacman -Rs --print` confirmed that no kept package requires any of
them.

Targets:

```
xf86-video-vesa xorg-bdftopcf xorg-docs xorg-fonts-100dpi xorg-fonts-75dpi
xorg-font-util xorg-iceauth xorg-mkfontscale xorg-server xorg-server-devel
xorg-server-src xorg-server-xephyr xorg-server-xnest xorg-server-xvfb
xorg-sessreg xorg-smproxy xorg-x11perf xorg-xbacklight xorg-xcmsdb
xorg-xcursorgen xorg-xdpyinfo xorg-xdriinfo xorg-xgamma xorg-xhost xorg-xkbevd
xorg-xkbutils xorg-xkill xorg-xlsatoms xorg-xlsclients xorg-xmodmap xorg-xpr
xorg-xrdb xorg-xrefresh xorg-xset xorg-xsetroot xorg-xvinfo xorg-xwd
xorg-xwininfo xorg-xwud
```

`xorg-xauth`, `xorg-xinput`, and `xorg-xev` are **intentionally kept**: they are
tiny and useful for SSH X11 forwarding and input debugging.

**Important side effect.** `xorg-docs` is the only package keeping `man-db`
(and `libpipeline`) installed, and `man-db` provides `man`. `man-pages` is
explicitly installed, so you clearly want manual pages. Mark `man-db` explicit
first; then the recursive removal cannot take it:

```bash
sudo pacman -D --asexplicit man-db
sudo pacman -Rns <the 39 packages above>
man ls    # must still work
```

If you would rather keep the 12 MiB of bitmap fonts for an old X app or a
remote X client, drop `xorg-fonts-100dpi` and `xorg-fonts-75dpi` from the list.

## C. Qt5 stack (2 explicit → 6 packages, 109.5 MiB)

Targets: `qt5ct` and `qt5-wayland`; pacman also removes `qt5-base`,
`qt5-declarative`, `qt5-svg`, and `qt5-translations`.

There is no Qt5 application on this machine:

- Packet Tracer is a self-contained AppImage (`pacman -Qi packettracer` →
  `Depends On: None`), so it does not need system Qt5.
- Quickshell, qt6ct, and the current desktop stack use Qt6.
- `~/.config/qt5ct/` does not exist; only `~/.config/qt6ct/` does.

```bash
sudo pacman -Rns qt5ct qt5-wayland
```

If Packet Tracer fails to start after this, that is the one thing to re-check;
reinstall `qt5-base` if it does. It should not, because the AppImage bundles its
own libraries.

## D. Unused tools with no consumer (9 explicit → 28 packages, 121.8 MiB)

| Package | Size | Evidence |
| --- | ---: | --- |
| `inetutils` | 1.1 MiB | Provides `ftp`, `telnet`, `rsh`, `hostname`, etc.; no config, bind, or history reference. |
| `gum` | 13.7 MiB | No script, bind, or history reference. |
| `hyprsunset` | 0.3 MiB | No autostart, bind, or script reference. |
| `tumbler` | 0.9 MiB | No file manager installed (no Thunar/Nautilus/Dolphin); no thumbnailer consumer. |
| `ffmpegthumbnailer` | 0.3 MiB | Only an optional dependency of `tumbler`. |
| `libva-intel-driver` | 7.8 MiB | Legacy i965 driver. Alder Lake UHD 730 uses `intel-media-driver` (iHD), which is installed. `LIBVA_DRIVER_NAME=nvidia` forces the NVIDIA path anyway. |
| `android-file-transfer` | 2.7 MiB | No profile, no app-data dir, no recently-used entry, no history. |
| `libvips` | 5.7 MiB | Explicit, but only required by `appstream`. |
| `appstream` | 18.5 MiB | Dependency-reason; `Required By: None`; only `Optional For: gettext`, so `pacman -Qdt` hides it. Nothing needs it. |

```bash
sudo pacman -Rns inetutils gum hyprsunset tumbler ffmpegthumbnailer \
  libva-intel-driver android-file-transfer libvips appstream
```

Recursive dependencies that go with them: `libxmlb`, `libfyaml`, `libblake3`,
`onetbb`, `hwloc`, `openexr`, `openjph`, `imath`, `libraw`, `libmatio`, `hdf5`,
`libaec`, `libexif`, `libcgif`, `cfitsio`, `taglib`, `android-udev`, `libmtp`,
`libxfce4util`.

Check before running: if you use `appstreamcli`, an Android phone over MTP, or
the legacy i965 VA-API path on older hardware, keep the corresponding package.

## Review — needs your decision (15 explicit, 1.93 GiB)

These are plausible removals but depend on your current work. Nothing here was
removed.

| Package | Size | Evidence | Recommendation |
| --- | ---: | --- | --- |
| `visual-studio-code-bin` | 1057.4 MiB | Last log 2026-10-28; Antigravity IDE last used 2026-11-24; Neovim is the primary editor. | **Largest single win.** Remove unless you still rely on VS Code extensions or the debugger. |
| `firefox` | 306.5 MiB | No `~/.mozilla` profile; Chromium is the default for HTML/PDF; no history. | Remove. |
| `packettracer` | 384.2 MiB | `~/pt` data last touched 2026-10-29; 384 MiB course tool. | Keep until the networking course/lab is finished, then remove. |
| `wireshark-cli` | 100.6 MiB | No history; provides `tshark`/`dumpcap`. | Keep if networking labs need it; otherwise remove. `tcpdump` stays either way. |
| `nodejs` + `npm` + `fnm` | 80.2 MiB | `fnm` last used May 2026; OpenCode is a standalone binary; npm depends on node. | Keep only if JS/TS projects are active; otherwise remove all three together. |
| `protobuf` | 18.9 MiB | No history; provides `protoc`. | Keep if you build protobuf projects. |
| `meson` | 16.9 MiB | No history. | Keep if you build Meson projects. |
| `bear` | 4.5 MiB | No history; generates `compile_commands.json` for clangd. | Keep if clangd needs it. |
| `acpica` | 2.1 MiB | No history; ACPI table tooling. | Small; keep if you debug firmware/ACPI. |
| `stress` | 0.1 MiB | No history. | Tiny; keep for load tests. |
| `asciiquarium` | 0.03 MiB | Fun. | Your call. |
| `cmatrix` | 0.09 MiB | Fun. | Your call. |
| `cowsay` | 0.04 MiB | Fun. | Your call. |

Suggested order if you want to reclaim space without risk: remove VS Code and
Firefox first (1.33 GiB), keep Packet Tracer until the course ends, and decide on
the Node toolchain when you next touch a JS project.

## Keep — why (152 explicit, 4.40 GiB)

The full table with per-package evidence is in the appendix. The reasoning
groups are:

- **Boot/firmware:** `linux`, `linux-firmware`, `linux-headers` (DKMS build for
  `nvidia-open-dkms`), `intel-ucode`, `grub`, `efibootmgr`, `os-prober`
  (`GRUB_DISABLE_OS_PROBER=false`), `dosfstools`, `mtools`, `sof-firmware`.
- **GPU/hybrid:** `nvidia-open-dkms`, `nvidia-utils`, `lib32-nvidia-utils`,
  `nvidia-prime`, `libva-nvidia-driver-git`, `intel-media-driver`,
  `vulkan-intel`, `mesa-utils`, `libva-utils`, `vulkan-tools`,
  `switcheroo-control`, `nvtop`.
- **Desktop/session:** `hyprland`, `quickshell`, `kitty`, `hyprlock`,
  `hypridle`, `hyprpicker`, `hyprpolkitagent`, `awww`,
  `grimblast-git`, `wl-clipboard`, `cliphist`, `playerctl`, `pamixer`,
  `pavucontrol`, `brightnessctl`, `bluetui`+`bluez`, `impala`+`iwd`, the
  PipeWire stack, `xdg-desktop-portal-*`, `qt6ct`/`qt6-wayland`.
- **Theme/appearance:** `papirus-icon-theme`, `materia-gtk-theme`, `inter-font`,
  `ttf-cascadia-code-nerd`, `noto-fonts`, `noto-fonts-emoji`, `python-pywal`,
  `python-haishoku`, `python-colorthief`, `imagemagick`, `starship`,
  `git-delta`, `bat`, `eza`, `fzf`, `zoxide`, `btop`, `fastfetch`.
- **Development:** `base-devel`, `gcc`, `make`, `cmake`, `rust`, `python`,
  `python-pip`, `uv`, `git`, `gdb`, `ripgrep`, `fd`, `neovim`, `yazi`, `tree`,
  `7zip`, `zip`/`unzip`/`unrar`, `aria2`, `wget`/`curl`, `openssh`, `rsync`,
  `reflector`, `pacman-contrib`.
- **Networking/labs:** `bind`, `smbclient`+`cifs-utils`, `tcpdump`,
  `traceroute`, `nethogs`, `openbsd-netcat`, `tailscale`, `cloudflared`.
- **Containers:** `docker`, `docker-compose`, `nvidia-container-toolkit`
  (`/etc/docker/daemon.json` registers the NVIDIA runtime).
- **Applications:** `chromium`, `antigravity-ide`, `libreoffice-fresh` and
  `libreoffice-fresh-en-gb`, `mpv`+`mpv-mpris`, `zathura`+
  `zathura-pdf-poppler`, `obs-studio`, `gnome-calculator`, `libqalculate`,
  `peaclock`, `localsend-bin`.
- **eBPF:** `bcc`, `bcc-libbpf-tools`, `python-bcc`.
- **Small diagnostics/fun:** `alsa-utils`, `ncdu`, `htop`, `ps_mem`, `smem`,
  `powertop`, `nano`, `acpica`, `stress`, `asciiquarium`, `cmatrix`, `cowsay`.

Several keeps have no direct config hit (for example `alsa-utils`, `tcpdump`,
`traceroute`, `vulkan-tools`) but have a clear diagnostic role and are small.
Do not remove a tool just because its name appears only in this audit.

## Verification and rollout

Before any removal:

```bash
pacman -Qdt                 # expect exactly simde, uthash, yay-debug
pacman -Rs --print <set>    # read the package list; no changes
```

After each group, verify the session still works:

```bash
hyprctl configerrors
systemctl --user list-units --state=failed
man ls
vainfo
qalc 2+2
qs                                   # Quickshell
```

Then regenerate the manifests so the repo matches reality:

```bash
pacman -Qqe | grep -vxF -f <(pacman -Qqem) > packages/pacman-explicit.txt
pacman -Qqem > packages/aur-foreign.txt
```

Rollback is the pacman cache: `sudo pacman -S <package>` reinstalls the exact
cached version while it is still present. The manifests are the authoritative
list of what was there before the audit.

## Appendix — all 216 explicit packages

| Package | MiB | Verdict | Evidence / note |
| --- | ---: | --- | --- |
| `7zip` | 6.5 | keep | history×3 |
| `acpica` | 2.1 | review | small; keep if you debug ACPI tables |
| `alsa-utils` | 2.5 | keep | PipeWire CLI tools (alsamixer, aplay) |
| `android-file-transfer` | 2.7 | **remove** | no profile, recently-used entry, or history |
| `antigravity-ide` | 568.2 | keep | history×30, desktop |
| `aria2` | 5.4 | keep | history×2 |
| `asciiquarium` | 0.0 | review | fun; your call |
| `awww` | 10.6 | keep | running, hypr×2, cfg×3 |
| `base` | 0.0 | keep | meta package |
| `base-devel` | 0.0 | keep | meta package |
| `bash-completion` | 1.0 | keep | shell completion |
| `bat` | 6.9 | keep | cfg×2 |
| `bcc` | 2.9 | keep | eBPF tooling; history 10 |
| `bcc-libbpf-tools` | 17.4 | keep | eBPF tooling |
| `bear` | 4.5 | review | no history; keep if clangd needs compile_commands.json |
| `bind` | 7.2 | keep | DNS lab tooling (named); history×2 |
| `bluetui` | 3.1 | keep | hypr×1, cfg×3 |
| `bluez` | 1.8 | keep | required by bluetui |
| `bluez-utils` | 3.8 | keep | bluetoothctl; bluetooth.service is enabled |
| `brightnessctl` | 0.0 | keep | hypr×1, cfg×4, history×36 |
| `btop` | 1.7 | keep | running, hypr×1, cfg×3, history×34, desktop |
| `chromium` | 447.6 | keep | running, hypr×3, cfg×4, history×2, desktop |
| `cifs-utils` | 0.3 | keep | required by smbclient |
| `cliphist` | 2.3 | keep | hypr×1, cfg×5, history×2 |
| `cloudflared` | 26.6 | keep | history 4; ~/.local/share/opentunnel |
| `cmake` | 105.9 | keep | CMakeTools data in ~/.local/share |
| `cmatrix` | 0.1 | review | fun; your call |
| `cowsay` | 0.0 | review | fun; your call |
| `curl` | 2.3 | keep | cfg×1, history×38, required by antigravity-ide appstream cfitsio cmake  |
| `docker` | 120.5 | keep | history 55; daemon config present |
| `docker-compose` | 29.1 | keep | docker compose in history |
| `dosfstools` | 0.4 | keep | EFI FAT filesystem tools |
| `dust` | 2.9 | keep | history×16 |
| `efibootmgr` | 0.1 | keep | GRUB EFI installation |
| `eza` | 1.8 | keep | cfg×1 |
| `fastfetch` | 2.0 | keep | history×2 |
| `fd` | 3.5 | keep | cfg×3, history×6 |
| `ffmpegthumbnailer` | 0.3 | **remove** | only optional for tumbler |
| `firefox` | 306.5 | review | no ~/.mozilla profile; not the default browser |
| `fnm` | 6.5 | review | last used May (node version manager) |
| `fzf` | 5.5 | keep | cfg×2 |
| `gcc` | 220.9 | keep | required by base-devel/clang/dkms/rust |
| `gdb` | 32.2 | keep | required by debugedit; optional for rust |
| `git` | 33.5 | keep | required by yay/gettext/npm/yazi |
| `git-delta` | 9.2 | keep | cfg×6 |
| `gnome-calculator` | 11.1 | keep | bound to XF86Calculator |
| `grimblast-git` | 0.0 | keep | hypr×1, cfg×1 |
| `grub` | 43.2 | keep | bootloader (/boot/grub present) |
| `gum` | 13.7 | **remove** | no script, bind, or history refs |
| `htop` | 0.4 | keep | history×2, desktop |
| `hypridle` | 0.3 | keep | running, hypr×2, cfg×3 |
| `hyprland` | 65.3 | keep | running, hypr×8, cfg×16, history×39, required by grimblast-git |
| `hyprlock` | 0.8 | keep | hypr×3, cfg×3 |
| `hyprpicker` | 0.2 | keep | hypr×1, cfg×2 |
| `hyprpolkitagent` | 0.3 | keep | polkit agent started by autostart |
| `hyprsunset` | 0.3 | **remove** | no autostart, bind, or script refs |
| `imagemagick` | 22.5 | keep | theme-system/generate-lockscreen.sh uses magick |
| `impala` | 5.1 | keep | hypr×1, cfg×3 |
| `inetutils` | 1.1 | **remove** | no refs; ftp/telnet/rsh client+server |
| `intel-media-driver` | 41.5 | keep | UHD 730 VA-API (iHD) |
| `intel-ucode` | 34.3 | keep | CPU microcode (GRUB loads it) |
| `inter-font` | 14.3 | keep | Quickshell Launcher uses Inter |
| `iwd` | 2.2 | keep | cfg×2, required by impala |
| `kitty` | 81.9 | keep | running, hypr×5, cfg×13, history×3, desktop |
| `kvantum` | 8.4 | keep | desktop |
| `less` | 0.3 | keep | hypr×1, cfg×1, history×16, required by man-db |
| `libnotify` | 0.2 | keep | hypr×6, cfg×10, history×1, required by visual-studio-code-bin |
| `libqalculate` | 16.1 | keep | qalc used by Quickshell launcher |
| `libreoffice-fresh` | 424.4 | keep | recently-used shows 92 opens |
| `libreoffice-fresh-en-gb` | 35.1 | keep | en-GB UI for LibreOffice |
| `libva-intel-driver` | 7.8 | **remove** | legacy i965; env forces LIBVA_DRIVER_NAME=nvidia; iHD is intel-media-driver |
| `libva-nvidia-driver-git` | 0.1 | keep | NVDEC/NVENC via LIBVA_DRIVER_NAME=nvidia |
| `libva-utils` | 3.2 | keep | vainfo for VA-API diagnostics |
| `libvips` | 5.7 | **remove** | only required by appstream |
| `linux` | 151.6 | keep | boot kernel |
| `linux-firmware` | 0.0 | keep | boot firmware |
| `linux-headers` | 326.8 | keep | DKMS build for nvidia-open-dkms; see §5 |
| `localsend-bin` | 53.6 | keep | used at least once (recently-used) |
| `make` | 1.7 | keep | required by base-devel/dkms |
| `man-pages` | 5.7 | keep | manual pages |
| `materia-gtk-theme` | 6.0 | keep | gtk-theme-name=Materia-dark |
| `mesa-utils` | 0.8 | keep | glxinfo/eglinfo for GPU diagnostics |
| `meson` | 16.9 | review | no history; keep if you build meson projects |
| `mpv` | 7.1 | keep | default application for video/mp4 |
| `mpv-mpris` | 0.0 | keep | MPRIS plugin for the default mpv |
| `mtools` | 0.4 | keep | EFI FAT maintenance |
| `nano` | 2.8 | keep | fallback terminal editor |
| `ncdu` | 0.5 | keep | disk-usage TUI |
| `neovim` | 30.5 | keep | hypr×2, cfg×10, desktop |
| `neovim-remote` | 0.1 | keep | nvr; editor integration helper |
| `nethogs` | 0.2 | keep | per-process network monitor |
| `nodejs` | 64.2 | review | fnm last used May; opencode is standalone; needed by npm |
| `noto-fonts` | 106.8 | keep | required by firefox steam webkit2gtk-4.1 |
| `noto-fonts-emoji` | 10.2 | keep | emoji rendering |
| `npm` | 9.5 | review | keep only if JS/npm projects are active |
| `nvidia-container-toolkit` | 46.9 | keep | /etc/docker/daemon.json registers nvidia runtime |
| `nvidia-open-dkms` | 109.0 | keep | RTX 3050 driver |
| `nvidia-prime` | 0.0 | keep | prime-run for the RTX 3050 |
| `nvtop` | 0.3 | keep | history×6, desktop |
| `obs-studio` | 26.8 | keep | config active 2026-11-05; OBS monitor bind |
| `openbsd-netcat` | 0.0 | keep | history×4 |
| `openssh` | 6.8 | keep | cfg×1, history×29 |
| `os-prober` | 0.1 | keep | GRUB_DISABLE_OS_PROBER=false |
| `packettracer` | 384.2 | review | user data last touched 2026-10-29; 384 MiB course tool |
| `pacman-contrib` | 0.1 | keep | paccache/checkupdates |
| `pamixer` | 0.3 | keep | hypr×1, cfg×1 |
| `papirus-icon-theme` | 111.5 | keep | gtk-icon-theme-name=Papirus-Dark |
| `pavucontrol` | 1.0 | keep | cfg×2, desktop |
| `peaclock` | 0.6 | keep | opened from the Quickshell clock |
| `pipewire` | 1.3 | keep | running, required by lib32-pipewire pipewire-audio pipewire-p |
| `pipewire-audio` | 4.5 | keep | required by pipewire-pulse |
| `pipewire-pulse` | 0.6 | keep | running |
| `playerctl` | 0.4 | keep | hypr×1, cfg×1 |
| `power-profiles-daemon` | 0.1 | keep | power-profiles-daemon.service enabled |
| `powertop` | 0.8 | keep | power diagnostics |
| `protobuf` | 18.9 | review | no history; keep if you build protobuf projects |
| `ps_mem` | 0.0 | keep | per-process memory report |
| `python` | 74.0 | keep | running, hypr×1, cfg×13, history×52, required by gdb gdb-common gobject-introspection kit |
| `python-bcc` | 0.7 | keep | eBPF Python bindings |
| `python-colorthief` | 0.1 | keep | theme-system colour extraction |
| `python-haishoku` | 0.0 | keep | theme-system colour extraction |
| `python-pip` | 16.7 | keep | history 9 |
| `python-pywal` | 0.3 | keep | cfg×10, history×2 |
| `qt5-wayland` | 6.1 | **remove** | no Qt5 app; Packet Tracer is a self-contained AppImage; Qt6 serves Quickshell/qt6ct |
| `qt5ct` | 0.9 | **remove** | no Qt5 app; Packet Tracer is a self-contained AppImage; Qt6 serves Quickshell/qt6ct |
| `qt6-wayland` | 5.2 | keep | required by quickshell |
| `qt6ct` | 0.7 | keep | hypr×1, cfg×1, desktop |
| `quickshell` | 6.1 | keep | running, hypr×5, cfg×10, history×54 |
| `reflector` | 0.2 | keep | mirrorlist refresh |
| `ripgrep` | 4.2 | keep | history×4 |
| `rsync` | 0.9 | keep | backup/copy tool |
| `rust` | 438.0 | keep | ~/.cargo touched 2026-10-15 |
| `smbclient` | 29.0 | keep | SMB client for network shares |
| `smem` | 0.0 | keep | proportional memory report |
| `sof-firmware` | 55.1 | keep | audio DSP firmware |
| `starship` | 11.8 | keep | cfg×1 |
| `steam` | 19.5 | keep | history×12, desktop |
| `stress` | 0.1 | review | small; keep if you use it for load tests |
| `sudo` | 7.8 | keep | history×72, required by base-devel |
| `switcheroo-control` | 0.1 | keep | hybrid-GPU D-Bus service |
| `tailscale` | 51.8 | keep | history 7 |
| `tcpdump` | 1.1 | keep | packet capture for networking labs |
| `traceroute` | 0.1 | keep | network path diagnostics |
| `tree` | 0.1 | keep | cfg×2, history×26 |
| `ttf-cascadia-code-nerd` | 99.0 | keep | Quickshell uses CaskaydiaCove Nerd Font |
| `ttf-dejavu` | 9.8 | keep | required by firefox steam webkit2gtk-4.1 |
| `tumbler` | 0.9 | **remove** | no thumbnailer consumer |
| `unrar` | 0.4 | keep | history×2 |
| `unzip` | 0.3 | keep | cfg×1, history×10 |
| `usbutils` | 0.4 | keep | required by steam |
| `uv` | 47.0 | keep | ~/.cache/uv touched 2026-10-28 |
| `vim` | 5.4 | keep | cfg×1, desktop |
| `visual-studio-code-bin` | 1057.4 | review | last log 2026-10-28; Antigravity 2026-11-24; nvim is primary |
| `vulkan-intel` | 43.7 | keep | required by steam |
| `vulkan-tools` | 1.9 | keep | vulkaninfo diagnostics |
| `wget` | 5.7 | keep | history×2 |
| `wireplumber` | 1.3 | keep | running, cfg×3, required by pipewire-pulse |
| `wireshark-cli` | 100.6 | review | no history; keep if networking labs need tshark/dumpcap |
| `wl-clipboard` | 0.1 | keep | running, hypr×1, cfg×3, history×4, required by cliphist |
| `wl-mirror` | 0.1 | keep | cfg×1 |
| `wlogout` | 0.1 | **removed** | replaced by `quickshell/power/PowerMenu.qml` on 2026-12-07; package and 13 orphaned dependencies removed the same day. |
| `xdg-desktop-portal-hyprland` | 1.0 | keep | history×3 |
| `xf86-video-vesa` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-bdftopcf` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-docs` | 0.8 | **remove** | X11-only; unused on Wayland |
| `xorg-font-util` | 0.2 | **remove** | X11-only; unused on Wayland |
| `xorg-fonts-100dpi` | 12.2 | **remove** | X11-only; unused on Wayland |
| `xorg-fonts-75dpi` | 10.6 | **remove** | X11-only; unused on Wayland |
| `xorg-fonts-encodings` | 0.6 | keep | required by libfontenc |
| `xorg-iceauth` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-mkfontscale` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-server` | 3.9 | **remove** | X11-only; unused on Wayland |
| `xorg-server-common` | 0.1 | keep | required by xorg-xwayland |
| `xorg-server-devel` | 1.2 | **remove** | X11-only; unused on Wayland |
| `xorg-server-src` | 21.3 | **remove** | X11-only; unused on Wayland |
| `xorg-server-xephyr` | 2.4 | **remove** | X11-only; unused on Wayland |
| `xorg-server-xnest` | 1.5 | **remove** | X11-only; unused on Wayland |
| `xorg-server-xvfb` | 2.0 | **remove** | X11-only; unused on Wayland |
| `xorg-sessreg` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-setxkbmap` | 0.0 | keep | required by xorg-server-common |
| `xorg-smproxy` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-x11perf` | 0.2 | **remove** | X11-only; unused on Wayland |
| `xorg-xauth` | 0.0 | keep | tiny; SSH X11 forwarding |
| `xorg-xbacklight` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xcmsdb` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xcursorgen` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xdpyinfo` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xdriinfo` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xev` | 0.0 | keep | tiny; input debugging |
| `xorg-xgamma` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xhost` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xinput` | 0.1 | keep | tiny; input debugging |
| `xorg-xkbcomp` | 0.2 | keep | required by xorg-server-common |
| `xorg-xkbevd` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xkbutils` | 0.1 | **remove** | X11-only; unused on Wayland |
| `xorg-xkill` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xlsatoms` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xlsclients` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xmodmap` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xpr` | 0.1 | **remove** | X11-only; unused on Wayland |
| `xorg-xrandr` | 0.1 | keep | required by steam |
| `xorg-xrdb` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xrefresh` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xset` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xsetroot` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xvinfo` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xwayland` | 2.4 | keep | required by hyprland |
| `xorg-xwd` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xwininfo` | 0.0 | **remove** | X11-only; unused on Wayland |
| `xorg-xwud` | 0.0 | **remove** | X11-only; unused on Wayland |
| `yay` | 11.9 | keep | history×12 |
| `yazi` | 34.1 | keep | hypr×1, cfg×4, desktop |
| `zathura` | 1.8 | keep | PDF viewer used from the shell |
| `zathura-pdf-poppler` | 0.0 | keep | PDF backend for zathura |
| `zip` | 0.6 | keep | history×4 |
| `zoxide` | 1.2 | keep | cfg×2, history×2 |
