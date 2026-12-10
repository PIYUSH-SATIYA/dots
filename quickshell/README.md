# Quickshell layout

Entry point: `shell.qml`, loaded by `hypr/scripts/shell-mode.sh`. It only
imports the surface directories and mounts them.

```
quickshell/
├── shell.qml                  # ShellRoot: bar, osd, notifications, launcher, power, overview
├── services/                  # non-visual state, imported by everything
│   ├── Colors.qml             # singleton, theme palette
│   ├── Stats.qml              # singleton, CPU/mem/temp/volume/brightness
│   ├── Osd.qml                # singleton, OSD state + volume/brightness writes
│   ├── LauncherHub.qml        # singleton, launcher open/mode/query
│   ├── NotificationHub.qml    # singleton, tracked notifications/toasts/DND
│   ├── Tui.qml                # singleton, TUI font/row tokens
│   └── SystemMetrics.qml      # bar stats collection
├── common/                    # shared widgets
│   ├── BarChunk.qml
│   ├── ControlButton.qml
│   ├── ControlMedia.qml
│   └── ControlSlider.qml
├── bar/                       # the bar window and its widgets
│   ├── Bar.qml
│   ├── BarActions.qml
│   ├── BarSliderDrawer.qml
│   ├── WorkspaceSwitcher.qml
│   ├── ClockDisplay.qml
│   ├── MediaPlayer.qml
│   ├── TrayArea.qml
│   └── status/                # audio, battery, bluetooth, brightness, network, power profile
│       ├── AudioStatus.qml
│       ├── BatteryStatus.qml
│       ├── BluetoothStatus.qml
│       ├── BrightnessStatus.qml
│       ├── NetworkStatus.qml
│       └── PowerProfileStatus.qml
├── notifications/
│   ├── NotificationCenter.qml # server, backdrop, control center
│   ├── NotificationToasts.qml # top-right banner stack
│   └── NotificationCard.qml
├── osd/
│   └── OsdWindow.qml
├── launcher/
│   ├── Launcher.qml           # entry: controller + window + IPC
│   ├── LauncherController.qml # orchestration: processes, activation, hub wiring
│   ├── LauncherModel.qml      # mode/query resolution, scoring, selection
│   ├── ClipboardController.qml# clipboard refresh/preview/delete/clear/edit
│   ├── LauncherWindow.qml     # panel layout, focus, scrolling
│   ├── SearchField.qml        # input + keyboard navigation
│   ├── views/
│   │   ├── ResultList.qml
│   │   ├── SymbolGrid.qml
│   │   ├── ThemeGallery.qml
│   │   ├── WallpaperGrid.qml
│   │   └── ClipboardPreview.qml
│   └── data/
│       ├── Utils.js           # pure normalize/score/URL helpers
│       └── Help.js            # static help-mode entries
├── power/
│   └── PowerMenu.qml
├── overview/
│   ├── Overview.qml           # entry: window + IPC
│   ├── OverviewWindow.qml     # full-screen 5x2 workspace map
│   └── OverviewCell.qml       # one workspace: layout, count, window cards
└── scripts/                   # python/bash helpers invoked by QML
```

Each directory has a `qmldir`. `services/` must list its singletons there
(`singleton Name 1.0 Name.qml`); other directories list their components so
imports are explicit and tooling can resolve them.

## Import rules

- A file imports sibling directories explicitly:
  `import "../services"`, `import "../common"`, `import "views"`.
- Do not rely on the config root: Quickshell loads `shell.qml`, but QML types
  are not global across directories.
- Singletons are only available after importing their directory.
- Keep `pragma Singleton` files in `services/` and declare them in
  `services/qmldir`.

## Launcher design

`Launcher.qml` is only composition: it creates `LauncherController`,
`LauncherWindow`, and the `launcher` IPC handler.

- **Model** owns mode/query resolution, scoring (`computeResults`), the
  selection index, and the catalog/remote item lists. It has no processes and
  no visuals.
- **Controller** orchestrates: catalog and remote-query `Process`es, the search
  debounce, activation, navigation, and `LauncherHub` lifecycle wiring. It
  forwards model properties so the window has one stable surface, and emits
  `focusRequested()` instead of touching focus itself.
- **ClipboardController** owns clipboard refresh, text/image preview, delete,
  clear, and edit, including their processes. It receives the controller as
  `launcher` for the current selection and catalog.
- **Window** owns `PanelWindow`, panel sizing, focus, and scrolling. It binds
  to controller properties and calls controller methods. Focus entry points
  are `focusInput()` (not `focus()`, which collides with `Item.focus`).
- **SearchField** owns the `TextInput` and all key handling. It takes a
  `controller` property because navigation must update the single selection.
- **Views** take the controller and read `results`/`selected` directly; they
  emit `activated(item)` for clicks. Keeping the selection in one place means
  the highlight cannot drift from the actual selection.

## Terminal visual language

The launcher and power menu are terminal-flavored, not terminal cosplay. The
goal is fewer boxes, not more:

- **Chrome**: square corners, one 1px outer border, opaque
  `Colors.background`. Inner content is separated by spacing and a single
  hairline above the status line. No boxes around rows, symbol cells, the
  clipboard preview, or wallpaper frames.
- **Type**: `Tui.font` (JetBrainsMono Nerd Font) everywhere, 12-15px. Result
  rows are just name + dimmed detail. No icon images, gutter `>` markers, kind
  tags, or grid lines.
- **Selection**: inverse video (solid `Colors.foreground` background, dark
  text) for launcher rows and symbol cells. The power menu uses a light tint
  plus an accent label because it is horizontal.
- **Search**: a plain monospaced query field with a muted placeholder; no
  prompt glyph and the default thin caret.
- **Status line**: only the clipboard mode has a footer (28px) with its extra
  actions and the current position (`1/100`). Other modes spend that space on
  results.
- **Clipboard**: borderless preview pane; text starts at the top, images fill
  the pane. No header bar.
- **Wallpapers**: uncaptioned two-column image grid; Tab switches between the
  current theme and all wallpapers.
- **Themes**: wallpaper samples make each theme recognizable at a glance;
  browsing is read-only until a theme is selected.
- **Overview**: a full-screen 5x2 workspace map with schematic window layouts
  and clickable window cards; `SUPER+grave` toggles it.
- **Power**: horizontal text-only actions, no icons or per-button borders.
  Hover or the arrow keys move the selection, Enter runs it, Escape closes.
  Logout uses `sh -c "hyprctl dispatch 'hl.dsp.exit()'"`, the same form that
  works from a terminal.

`services/Tui.qml` holds the shared font and row height so the two surfaces
stay consistent. Notification center/OSD/toasts still use the older rounded
widget styling.

## Adding or changing something

1. Put non-visual shared state in `services/` and declare it in `qmldir`.
2. Put a new surface in its own directory with a `qmldir`, then import and
   mount it in `shell.qml`.
3. Keep controllers free of visual references; use signals for focus/scroll.
4. Verify with:
   ```sh
   qmllint quickshell/shell.qml quickshell/*/*.qml quickshell/*/*/*.qml
   hyprctl configerrors
   hypr/scripts/shell-mode.sh restart
   qs ipc show
   ```
