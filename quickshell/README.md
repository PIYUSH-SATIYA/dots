# Quickshell layout

Entry point: `shell.qml` (loaded by `hypr/scripts/shell-mode.sh`). It only
instantiates the top-level surfaces; all logic lives in the files below.

## Top-level surfaces

| File | Role |
| --- | --- |
| `Bar.qml` | Hyprland bar window; composes the status widgets |
| `OsdWindow.qml` | Fullscreen overlay window for the OSD |
| `NotificationCenter.qml` | Notification server, backdrop, and control center |
| `NotificationToasts.qml` | Top-right transient banner stack |
| `Launcher.qml` | Application/file/clipboard/theme launcher controller and panel |
| `PowerMenu.qml` | Lock/suspend/logout/reboot/power overlay |

## Singletons

| File | Role |
| --- | --- |
| `Colors.qml` | Palette loaded from the generated theme |
| `Stats.qml` | CPU, memory, temperature, volume, brightness, network |
| `Osd.qml` | OSD text/visibility state and volume/brightness writes |
| `LauncherHub.qml` | Launcher open/mode/query state shared with IPC |
| `NotificationHub.qml` | Tracked notifications, toasts, DND, dedupe |

Singletons must stay in this directory: Quickshell loads them as types from the
config root, so moving them into a subdirectory would require a `qmldir`.

## Launcher components

`Launcher.qml` is the controller: mode/query derivation, result scoring via
`scripts/launcher-utils.js`, process management (catalog, clipboard, remote
query), activation, and IPC. The visual pieces are separate:

| File | Role |
| --- | --- |
| `LauncherSearchField.qml` | Search input, placeholder, keyboard navigation |
| `LauncherResultList.qml` | Row list for list-style modes |
| `LauncherSymbolGrid.qml` | Four-column symbol grid |
| `LauncherWallpaperCarousel.qml` | Horizontal snap carousel + its keys |
| `LauncherClipboardPreview.qml` | Clipboard text/image preview and notices |

`LauncherWallpaperCarousel` and `LauncherSearchField` take a `controller`
property (the launcher root) because navigation must update the single
`selected`/mode state; everything else is passed as plain properties.

## Bar and control widgets

`Bar.qml` composes `WorkspaceSwitcher`, `ClockDisplay`, `MediaPlayer`, `Stats`
widgets, `TrayArea`, and the status components (`AudioStatus`,
`BrightnessStatus`, `BatteryStatus`, `NetworkStatus`, `BluetoothStatus`,
`PowerProfileStatus`). `BarActions`/`BarSliderDrawer`/`ControlButton`/
`ControlSlider`/`ControlMedia`/`BarChunk` are the shared controls. Notification
cards are `NotificationCard.qml`.

## Scripts

| File | Role |
| --- | --- |
| `scripts/launcher-data.py` | Emits the launcher catalog and remote query results |
| `scripts/launcher-utils.js` | Pure normalize/score/URL helpers |
| `scripts/launcher-help.js` | Static help-mode entries |
| `scripts/dnd-audio.sh` | Mutes only OpenCode's audio stream for DND |
| `scripts/osd-*.sh` | Volume/brightness helpers |
| `scripts/clipboard-edit.sh` | Opens a clipboard entry in an editor |
| `scripts/bar-stats.sh` | One-shot stats collection |

## Adding a component

1. Put UI components in this directory (not a subdirectory) if they use the
   `Colors`/`Stats`/`Osd` singletons.
2. Keep state and process management in the owning controller; pass data down
   as properties and events up as signals (`activated(item)`) or through the
   existing `controller` property where navigation is shared.
3. Run `qmllint quickshell/*.qml`, then restart with
   `hypr/scripts/shell-mode.sh restart` and check `qs ipc show`.
