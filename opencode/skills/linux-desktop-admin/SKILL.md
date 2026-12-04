---
name: linux-desktop-admin
description: Troubleshoot Linux distributions, Arch package management, Hyprland/Wayland desktops, systemd, NVIDIA/Intel hybrid graphics, laptop power, and desktop utilities.
---

# Linux and desktop administration

## Establish the actual machine state
- Do not assume the user's current distro, laptop, desktop stack, bootloader, package manager, or GPU setup from old conversations. They have used multiple machines and changed operating systems. Verify with small commands such as `cat /etc/os-release`, `uname -a`, `lspci -k`, `systemctl --user`, and the relevant package query.
- Their history includes Arch Linux, Hyprland, Wayland, NVIDIA hybrid graphics, and tools such as Waybar, Walker, SwayNC, SwayOSD, and Quickshell. Treat those as useful hypotheses, not guaranteed current configuration.
- Distinguish system services from user services, XDG portals from desktop shell processes, kernel drivers from user-space libraries, and compositor config from application config.

## Diagnostic sequence
1. Identify scope: one app, user session, whole desktop, kernel/driver, network, power, or boot.
2. Read the existing configuration and service state before editing.
3. Inspect logs (`journalctl`, service status, application output) around the failure.
4. Check package ownership and version; on Arch, distinguish official repository packages (`pacman`) from AUR packages/helpers and Flatpak apps.
5. Make a minimal change, restart only the affected component, and verify behavior.

## Safety and operational details
- Back up config before rewriting it. Preserve user customizations and avoid replacing an entire configuration to fix one key.
- Never assume a package name, unit name, kernel parameter, or config syntax. Check installed versions and upstream docs; rolling-release behavior may differ from older tutorials.
- Do not blindly remove drivers, initramfs hooks, boot entries, encryption configuration, partitions, or display-manager packages.
- For NVIDIA/Intel hybrid graphics, verify the selected renderer, kernel modules, runtime libraries, and offload method separately. Avoid attributing all stutter or temperature issues to “Linux optimization” without measurements.
- For laptop temperatures or performance, measure sustained clocks, power, utilization, fan behavior, and workload. Do not recommend disabling safety limits as a first-line fix.
- For power management, distinguish policy from observed CPU/GPU behavior. Verify the actual governor/profile and effect under the same workload.

## Response format
Give the most likely root cause only when evidence supports it. Otherwise rank plausible causes and give the next diagnostic command. Explain the expected output and what each possible result would imply. Avoid a giant list of generic fixes.
