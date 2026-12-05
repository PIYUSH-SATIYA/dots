# 07 — Post-cleanup performance baseline

First idle measurement after the Phase 1–6 cleanup, taken from a genuine new
login shell. This is the "after" baseline that
[`docs/resource-usage-baseline.md`](../resource-usage-baseline.md) said to
capture; that older file stays as the pre-Quickshell historical reference.

## Why this run is valid

The previous two attempts (12:09 and 12:13) still reported `llvmpipe` because
the tty shell had sourced `bash/env` before `LIBGL_ALWAYS_SOFTWARE=1` was
removed. After a full reboot:

- `LIBGL_ALWAYS_SOFTWARE` is unset in the login shell, the systemd user
  manager, and the Hyprland process environment.
- Wayland EGL reports the Intel iGPU; GLX still reports the RTX 3050 through
  `__GLX_VENDOR_LIBRARY_NAME=nvidia`.
- `refresh-rate-switch.service` started from `hyprland-session.target`, logged
  `ok`, and switched the panel to 144 Hz.

## Conditions

- Date: 2026-12-05T12:19:45+05:30
- Kernel: `7.3.6-arch1-2`
- Hyprland: `0.57.2` (commit `11cbc6c`)
- Uptime: 1 minute (cold boot, cold page cache)
- Load average: `0.60 0.21 0.08`
- AC online: `1`
- Power profile: `balanced`
- Display: `eDP-1 1920x1080@144.00Hz`
- Desktop idle; no Chromium, editor, or agent windows open
- CPU: 5-second sample per process; memory: `/proc/<pid>/smaps_rollup`

## Renderers

```text
Wayland EGL: OpenGL core profile renderer: Mesa Intel(R) UHD Graphics (ADL-S GT0.5)
GLX: OpenGL renderer string: NVIDIA GeForce RTX 3050 6GB Laptop GPU/PCIe/SSE2
```

## Processes

| Component | PID | RSS MiB | PSS MiB | USS MiB | CPU % | Threads |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hyprland | 794 | 197.82 | 130.16 | 118.93 | 0.20 | 18 |
| quickshell | 861 | 240.26 | 156.03 | 137.33 | 0.20 | 14 |
| awww-daemon | 840 | 2.57 | 0.58 | 0.54 | 0.00 | 1 |
| xdg-desktop-portal-hyprland | 950 | 32.77 | 9.30 | 6.45 | 0.00 | 6 |
| xdg-desktop-portal-gtk | 890 | 28.60 | 13.25 | 11.30 | 0.00 | 6 |
| wireplumber | 942 | 33.53 | 18.23 | 15.95 | 0.20 | 9 |
| pipewire | 941 | 12.66 | 4.89 | 3.89 | 0.00 | 3 |
| pipewire-pulse | 985 | 10.44 | 2.23 | 1.76 | 0.00 | 3 |

Desktop UI total (Hyprland + Quickshell): **286.19 MiB PSS**.

## Totals

```text
               total        used        free      shared  buff/cache   available
Mem:            15Gi       3.5Gi        10Gi       491Mi       1.7Gi        11Gi
Swap:          4.0Gi          0B       4.0Gi

Total PSS (smem): 2.7G
```

## Failed user units

```text
  UNIT LOAD ACTIVE SUB DESCRIPTION

0 loaded units listed.
```

## Comparison with the legacy stack

The old baseline measured Waybar + SwayNC + SwayOSD + Walker + Elephant at
**260.74 MiB PSS** combined. Quickshell replaces all five with a single process
at **156.03 MiB PSS**, so the UI layer is roughly 100 MiB lighter, but this is
directional only: the old run had 16 h uptime and a different load average, and
PSS sharing differs between one large process and several small ones.

Total-system PSS (2.7 G) is not comparable across runs. It moves with uptime,
page cache, open applications, and background jobs, not just with the config
changes. Use the per-component table for regressions.

## Reproduction

The capture tool is tracked and on `PATH`:

```bash
capture-baseline                 # writes ~/.cache/baseline-<timestamp>.md
capture-baseline /tmp/run.md     # or an explicit path
```

Source: `tools/capture-baseline.sh`, symlinked from
`~/.local/bin/capture-baseline`. Re-run it under the same conditions (fresh
login, AC, `balanced`, idle desktop) before comparing numbers.
