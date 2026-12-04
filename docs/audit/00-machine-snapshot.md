# Machine snapshot — 2026-12-03

This is the baseline the rest of the audit refers to. Facts here were measured
on the live machine, not copied from old notes.

## Hardware / OS

| Item | Value |
| --- | --- |
| Distro | Arch Linux (rolling) |
| Kernel | 7.3.6-arch1-2 |
| CPU | Intel Core i5-12450HX (12 threads) |
| RAM | 15 GiB |
| GPU | Intel UHD (iGPU) + NVIDIA RTX 3050 6 GB Laptop (hybrid) |
| Display | eDP-1, 1920x1080, 144 Hz on AC / 60 Hz on battery |
| Session | Hyprland 0.57.2 (Wayland) |
| Shell | Quickshell 0.3.2 |
| Terminal | kitty 0.51.1 |
| Editor | Neovim 0.12.6 (LazyVim) |
| Agent | OpenCode 2.4.3 |
| Packages | 976 installed, 215 explicitly installed |

## Repo

| Item | Value |
| --- | --- |
| Path | `/home/pbs/.config` (the whole `.config` is the repo) |
| Remote | `github.com/PIYUSH-SATIYA/dots` (**public**) |
| Branch | `master` (audit runs on `agent/config-audit`) |
| Tracked files | 181 |
| `.git` size | 4.7 MB |
| Ignored bulk | Chromium, VS Code, LibreOffice, Firefox runtime, OBS |

## What is actually running

- Hyprland + `hypridle`
- Quickshell (bar, OSD, notification daemon, launcher)
- kitty (3 windows at snapshot time)
- pipewire + wireplumber + pipewire-pulse
- xdg-desktop-portal (+ gtk, hyprland, document, permission-store)
- polkit GNOME agent
- two `wl-paste` watchers feeding `cliphist`
- `refresh-rate-switch.service` (udev-driven, no polling)

Enabled user units: `refresh-rate-switch`, `wireplumber`, `xdg-user-dirs`,
`p11-kit-server.socket`, `pipewire-pulse.socket`, `pipewire.socket`.

## Method (and limits)

Every claim in the audit is based on at least one of:

1. **Installed** — `pacman -Q` / `command -v`.
2. **Running** — `ps`, `systemctl --user`.
3. **Referenced** — grep of active Hyprland/Quickshell/bash/systemd configs.
4. **Used** — `~/.bash_history` frequency (only 2128 lines, so weak evidence).

Limits:
- File `atime` is unreliable under `relatime`; mtime only shows last edit.
- Shell history only covers bash interactive commands, not GUI launches.
- “Not used” therefore means *no evidence of use*, not proof of absence.

## Credential finding (corrected)

`github-copilot/auth.db` is tracked in a public repository, but the **committed
blob is an empty 4 KB SQLite shell** — it has no tables and no token rows. The
live token exists only in the local file/WAL and was checkpointed into the
working file by this audit's read query. No token was pushed.

Still untrack the file and ignore `github-copilot/`: credential stores do not
belong in Git. See `04-git-tracking.md`.

`chromium-flags.conf` contains an OAuth client secret that looks like Chromium's
built-in shared client credential, not a personal one. If you generated it,
rotate it.

## Areas owned by this audit

| # | Area | Document |
| --- | --- | --- |
| 1 | Theme system | `01-theme-system.md` |
| 2 | Config inventory / orphans | `02-config-inventory.md` |
| 3 | Notifications / redundancy | `03-notifications.md` |
| 4 | Git tracking / restore gaps | `04-git-tracking.md` |
| 5 | Phased action plan | `05-action-plan.md` |
| 6 | Shell, session, app configs | `06-shell-session.md` |
