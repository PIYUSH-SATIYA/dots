# Quickshell layout

Entry point: `shell.qml`, loaded by `hypr/scripts/shell-mode.sh`. It only
imports the surface directories and mounts them.

```
quickshell/
├── shell.qml                  # ShellRoot: bar, osd, notifications, launcher, power
├── services/                  # non-visual state, imported by everything
│   ├── Colors.qml             # singleton, theme palette
│   ├── Stats.qml              # singleton, CPU/mem/temp/volume/brightness
│   ├── Osd.qml                # singleton, OSD state + volume/brightness writes
│   ├── LauncherHub.qml        # singleton, launcher open/mode/query
│   ├── NotificationHub.qml    # singleton, tracked notifications/toasts/DND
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
│   │   ├── WallpaperCarousel.qml
│   │   └── ClipboardPreview.qml
│   └── data/
│       ├── Utils.js           # pure normalize/score/URL helpers
│       └── Help.js            # static help-mode entries
├── power/
│   └── PowerMenu.qml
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
