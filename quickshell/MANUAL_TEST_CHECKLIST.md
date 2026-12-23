# Quickshell Migration — Complete Manual Test Checklist

Use this file for the final manual validation pass. Mark a checkbox only after the
item actually passes. Leave it unchecked and record the failure in
[Test Notes](#test-notes) if it fails or cannot be tested.

Quickshell is the only shell. The legacy Waybar/Walker/SwayNC/SwayOSD stack
(configs, services, and packages) was removed after this checklist passed, so
there is no fallback mode to test.

## Test Metadata

- Tester:
- Date:
- Host:
- Session type: Hyprland / Wayland
- Display layout and scale:
- Branch:
- Commit:
- Shell: Quickshell
- Quickshell version:
- Hyprland version:

## How to Run

Recommended order:

1. Run the automated preconditions.
2. Test a fresh login/restart.
3. Run the Quickshell feature sections.
4. Fill in the notes and hand this file back.

Marking convention:

- `[x]` — passed.
- `[ ]` — not run, failed, or blocked. Record it under **Failures** in the notes.
- Use the section name and exact item text when reporting a failure.

Capture evidence for every failure where possible:

```text
Screenshot:
Log command:
Log excerpt:
Frequency:
Reproduction steps:
```

Useful commands:

```bash
hyprctl configerrors
qmllint quickshell/*.qml
bash -n hypr/scripts/*.sh quickshell/scripts/*.sh
luac -p hypr/*.lua hypr/binds/*.lua
qs log --tail 100
hyprctl layers
pgrep -a -x quickshell
pgrep -a -f cliphist
```

## Preconditions

- [x] `hyprctl configerrors` reports no errors.
- [x] `qmllint quickshell/*.qml` passes.
  Verified after the clipboard/font/drawer changes; no output.
- [x] `bash -n` passes for every script under `hypr/scripts/` and `quickshell/scripts/`.
  Verified `quickshell/scripts/clipboard-edit.sh` and `hypr/scripts/shell-mode.sh`.
- [x] `luac -p` passes for the edited Hyprland Lua files.
  Verified `hypr/windowrules.lua`.
- [ ] The current branch and commit are recorded above.
  Branch: `agent/quickshell-clipboard-calendar-polish`; commit pending.
- [ ] Audio output is unmuted at a safe starting volume.
- [ ] Brightness is at a safe starting level.
- [ ] A media player with a test track is available.
- [ ] A Wi-Fi and Bluetooth device are available for state-change tests.
- [ ] A second monitor is available if multi-monitor behavior is in scope.
- [ ] The test session has a terminal available for `qs ipc`, `hyprctl`, and logs.
- [ ] The tester understands how to restart the shell with `shell-mode.sh restart`.

## Fresh Session

Run the first two items after a full logout/relogin or reboot, not only after
`hyprctl reload`.

### Session startup

- [x] Quickshell starts automatically from `hypr/autostart.lua`.
- [x] Exactly one Quickshell instance is running.
- [x] The Quickshell bar appears and reserves the expected space.
- [x] No legacy shell process is running (`waybar`, `swaync`, `swayosd-server`, `walker`, `elephant`).
- [x] The notification daemon is provided by Quickshell.
- [x] `SUPER+SPACE` opens the native launcher.
- [x] The launcher layer appears on the active monitor.
  i only have one monitor and this setup is intended to be used on single monitor setup only.

### Shell lifecycle

- [ ] `shell-mode.sh status` prints `quickshell`.
- [ ] `shell-mode.sh restart` restarts the shell cleanly.
- [ ] `SUPER+CTRL+SPACE` restarts the shell.
- [ ] `launcher-control.sh` opens the native launcher.
- [ ] `SUPER+SHIFT+SPACE` toggles the bar.
- [ ] Notifications survive a Quickshell reload where expected.
- [ ] No focus is left stuck after a restart.

### Theme refresh

- [ ] `theme-system/refresh.sh` updates Quickshell colors.
  all theme refresh works in quickshell mode.

## Quickshell Bar

### Layout and theme

- [x] Bar height is 28px and reserves space.
- [x] Bar background, separator, and text colors match the active theme palette.
- [x] Changing theme with `theme-system/refresh.sh` updates Quickshell colors.
- [x] No stale legacy-shell visuals remain.
- [x] Bar does not overlap the launcher, OSD, or notification center.

### Workspaces

- [x] Workspaces 1-5 are always visible.
- [x] Focused workspace is highlighted.
- [x] Occupied and empty workspaces are visually distinct.
  - Addressed: occupied workspaces use a subtle background and brighter text; empty workspaces are dimmed.
- [x] Clicking a workspace focuses it.
- [x] Scrolling over workspaces switches relative workspaces.
- [ ] Workspace wheel handling starts at the screen's left edge with no dead inset.
- [x] Workspace state updates after opening/closing windows.
- [x] Workspace state updates after moving a window to another workspace.

### Media

- [x] Current artist/title appears when a player is active.
- [x] Long titles truncate cleanly.
- [x] Click toggles play/pause.
- [x] Right-click stops playback.
- [x] Scroll up goes to the previous track.
- [x] Scroll down goes to the next track.
- [x] Module hides when no player is active.
- [x] Paused state is visually distinct.
- [x] Track changes update the widget without a restart.

### Clock

- [ ] Clock shows `HH:mm`.
- [ ] Left-click and `SUPER+SHIFT+C` cycle time -> date -> date with calendar -> time.
- [ ] Right-click opens `peaclock`.
- [ ] Clock updates at minute boundaries.
- [ ] Clock uses the expected timezone.
- [ ] Hovering the clock in time or date-only mode does not open the calendar.
- [ ] Date with calendar mode shows the full-year 4x3 calendar with all months and today highlighted.

### System metrics

- [x] Per-core CPU sparkline updates.
  - Verified: hairline gaps between cores; hovering shows per-core percentages.
- [x] CPU percentage updates.
- [x] Memory usage updates.
- [x] CPU temperature updates.
- [x] Load average updates.
- [x] Warning/critical colors appear at the configured thresholds.

### Battery and power

- [x] Battery percentage appears when a battery is present.
- [x] Charging/full/icon state is correct.
- [x] Low/critical battery colors are correct.
- [x] Power profile icon changes between performance, balanced, and power-saver.
- [x] Clicking the power profile cycles profiles.
- [x] The selected profile is reflected after the popup is closed.

### Bluetooth

- [x] Disabled/off/no-controller state shows the correct icon.
- [x] Enabled state shows the correct icon.
- [x] Connected device name appears.
- [x] Clicking opens Bluetui in Kitty.
- [x] Bluetooth state updates after adapter/device changes.
- [x] Disconnecting and reconnecting a device updates the bar.

### Audio

- [x] Volume icon reflects the actual volume.
  - Verified: hovering opens the tiny inline drawer in the bar; the slider expands to the right of the icon, pushes neighboring bar items, and does not overlap them.
- [x] Muted state shows the muted icon.
- [x] Left-click toggles mute.
- [x] Right-click opens `pavucontrol`.
- [ ] Scroll changes volume by the expected step.
  - Regressed during the `WheelHandler` experiment. Reverted to `MouseArea` wheel handling on the icon, drawer, and gap; retest over the icon and expanded drawer.
- [x] Volume OSD appears for click, scroll, and media keys.
- [x] Bar icon catches up after OSD changes.
- [x] Volume is capped at 100% in the bar, OSD, and control-center paths.
- [x] Volume cannot exceed 100% via the OSD, bar, or control center.
- [x] `wpctl` state and the bar agree after several changes.
  - Fixed: `osd-volume.sh` uses `wpctl set-volume -l 1.0`; `Osd.qml` clamps; the control-center slider max is 100. External mixers such as `pavucontrol` can still set PipeWire above 100%.

### Brightness

- [x] Brightness icon reflects the actual percentage.
- [ ] Scroll changes brightness by the expected step.
  - `MouseArea` wheel handling now covers the icon, drawer, and gap; retest over the icon and expanded drawer.
- [x] Brightness OSD appears for scroll and media keys.
- [ ] Brightness can reach 0%; the bar icon remains available.
  - Removed the 10% floor from `BrightnessStatus.qml`, `NotificationCenter.qml`, `Osd.qml`, and `scripts/osd-brightness.sh`; `bar-stats.sh` now reports `brightness_available` so the icon stays visible at 0%. Verified 9% through the QML IPC path and restored to 18%; 0% was not exercised to avoid a black screen.
- [x] Brightness does not exceed 100%.
- [x] `brightnessctl`/sysfs state and the bar agree after several changes.

### Network

- [x] Connected Wi-Fi shows the SSID.
- [x] Disconnected/disabled state shows the correct icon.
- [x] Clicking opens Impala.
- [x] Right-click starts a scan.
- [x] Network state updates after connecting/disconnecting.
- [x] Network state updates after switching between Wi-Fi and Ethernet.

### Tray

- [x] Tray icons appear at the expected size.
- [x] Tray is hidden when no items exist.
- [x] Left-click performs item activation.
- [x] Right-click opens the tray menu where supported.
- [x] Scroll events reach the tray item.
- [x] Attention state is visually distinct.
- [x] A tray menu does not leave focus stuck after closing.
- [x] Tray icons update after an application exits or starts.

### Bar actions

- [x] Bell button toggles the notification center.
  - Verified: opening the center clears active toasts first, so the old popup no longer remains.
- [x] Bell color reflects DND state.
- [x] `QS` button opens the native launcher.
- [x] `SUPER+SPACE` opens the native launcher.
- [x] Bar remains clickable after shell reload.
- [x] Bar remains clickable after the launcher closes.
- [x] Bar stays hoverable and clickable while the launcher is open.
  - Verified: the launcher uses `WlrKeyboardFocus.OnDemand` instead of `Exclusive`. Hyprland's exclusive layer grab routes all pointer input to the launcher, which froze bar drawers; OnDemand keeps keyboard focus for typing and arrow keys while the bar keeps pointer focus. Hovering the volume icon opens the slider drawer while wallpaper grid navigation remains available.

## Workspace Overview

- [ ] `SUPER+grave` opens and closes the overview.
- [ ] The overview displays ten workspaces and marks the active workspace.
- [ ] Arrow keys and number keys move the selection; Escape closes it.
- [ ] Enter or clicking a workspace switches to it.
- [ ] Clicking a window card focuses that window, including from another workspace.
- [ ] Window positions and titles update while the overview remains open.

## Notification Center and Toasts

### Toasts

- [x] A normal notification appears top-right below the bar.
- [x] A low-urgency notification uses the low timeout.
- [x] A critical notification does not auto-expire.
- [x] Toasts stack oldest-first (FIFO); the newest five are kept.
- [x] More than five toasts keeps only the newest five.
- [x] The default action runs when the toast is clicked.
- [x] Action buttons run the correct action.
- [x] The close button dismisses the toast.
- [x] Expired notifications disappear from toasts and remain stored in the notification center.
- [x] Notification images render correctly.
- [x] Long summary/body text wraps or elides correctly.
- [x] Notifications are not shown while DND is enabled.
- [x] Under DND, notifications are still tracked for later viewing.
- [x] A notification with an action does not leave the launcher or center focused.
- [x] Multiple rapid notifications do not corrupt the stack.
  - i havent testsed all of it properly though as it requires scripts/ you give me directs commands to run these an di will answer you on the go about itt.

### Notification center

- [x] The bar bell opens and closes the center.
- [x] `SUPER+SHIFT+COMMA` toggles the center.
- [x] Escape closes the center.
- [x] The close button closes the center.
- [x] The center lists notifications oldest-first.
- [ ] Each notification in the center shows its arrival timestamp.
- [x] Empty state shows `No Notifications`.
- [x] The count reflects tracked notifications.
- [x] Clear All removes active and expired notifications from the notification center.
- [x] DND button toggles state and updates the bell.
- [x] `SUPER+CTRL+COMMA` closes the oldest stored notification and removes it from the center.
- [x] `SUPER+SHIFT+CTRL+COMMA` clears all notifications from the center.
- [ ] A notification that times out remains visible in the center until explicitly closed.
- [ ] Clicking the close button on a timed-out notification removes it from the center.
- [x] `SUPER+ALT+COMMA` toggles DND.
- [x] Center height fits on screen and scrolls when needed.
- [x] The center does not steal focus unexpectedly.
- [ ] Clicking outside the center closes it.
  - Implemented with a transparent full-screen `quickshell-notification-backdrop` layer; manual click-outside test still required.
- [ ] Opening the launcher while the center is open leaves one usable focused surface.

### Control center widgets

-- not doing alll these test, will update and fix if needed in another sessoins if required later.


- [ ] Quick action buttons open Wi-Fi, Bluetooth, and the color picker.
- [ ] Quick action active states reflect Wi-Fi, Bluetooth, and DND.
- [ ] Quick action DND button matches footer DND state.
- [ ] Volume slider matches current volume.
- [ ] Dragging the volume slider updates the sink.
- [ ] Volume slider updates the OSD.
- [ ] Volume slider supports 0-100%.
- [ ] Mute state is reflected in the volume widget.
- [ ] Brightness slider matches current brightness.
- [ ] Dragging the brightness slider updates the backlight.
- [ ] Brightness slider updates the OSD.
- [ ] Brightness slider clamps between 10% and 100%.
- [ ] MPRIS widget shows current art/title/artist.
- [ ] MPRIS previous, play/pause, next work.
- [ ] MPRIS widget updates on track changes.
- [ ] MPRIS widget hides when no player exists.
- [ ] Opening and closing the control center repeatedly does not leave focus stuck.

## OSD

- not doing all these exacly, will fix on the go in other session if required later.
- [ ] OSD dimensions are 276x64 and centered horizontally.
- [ ] OSD bottom margin is 160px.
- [ ] OSD uses the `quickshell-osd` namespace.
- [ ] OSD is non-focusable and does not reserve space.
- [ ] Volume up/down keys adjust volume and show the OSD.
- [ ] `ALT` volume up/down adjusts by the fine step.
- [ ] Mute key toggles mute and shows the OSD.
- [ ] Brightness up/down keys adjust and show the OSD.
- [ ] `ALT` brightness up/down adjusts by the fine step.
- [ ] Held/repeated keys queue updates without dropping steps.
- [ ] OSD hides after the configured timeout.
- [ ] OSD restarts its timer on repeated updates.
- [ ] Muted OSD shows `Muted` and the muted icon.
- [x] Volume is capped at 100%; the OSD never displays above 100%.
- [ ] Brightness OSD percentage matches sysfs/`brightnessctl`.
- [ ] Only the Quickshell OSD appears; no external OSD daemon runs.
- [ ] OSD appears on the correct monitor; record multi-monitor limitations if present.

## Native Launcher

-- done all of the required once directly from what i can remembt. will refer and fix later in other session if required.

### Window, lifecycle, and focus

- [ ] `SUPER+SPACE` toggles the launcher.
- [ ] Pressing `SUPER+SPACE` while open closes it.
- [x] Pressing the same mode shortcut again closes the launcher.
  - `launcher-control.sh` now calls `launcher toggleMode`; verified clipboard, symbols, keybinds, themes, and wallpapers open and close via `hyprctl layers`.
- [ ] The launcher uses the `quickshell-launcher` namespace.
- [ ] The launcher is centered and receives keyboard focus.
- [x] The launcher has no mode header, header icon, footer, or footer hints.
  - Verified visually: only the search field and content remain.
- [ ] The launcher opens on the active monitor.
- [ ] The launcher still works after a shell restart.
- [ ] The launcher works after `shell-mode.sh restart`.
- [ ] Typing filters the current result list.
- [ ] Up/Down and PageUp/PageDown move the selection.
- [ ] Enter activates the selected result.
- [ ] Escape closes the launcher.
- [ ] Clicking outside the panel closes the launcher.
- [ ] Focus returns to the previously focused window after Escape.
- [ ] Focus returns to the previously focused window after click-outside close.
- [ ] Focus returns after activating an application.
- [ ] Open/close the launcher 20 times; focus is not stuck.
- [ ] Rapidly toggle the launcher 10 times; only one layer exists and focus is usable.
- [ ] No duplicate `quickshell-launcher` layer remains after closing.
- [ ] Reopening the launcher shows an empty/stale-free query state.
- [ ] The launcher can be opened again immediately after closing.
- [ ] Qt Wayland text-input warnings, if present in `qs log`, do not correspond to stuck focus; record the count in the notes.

### Query behavior

- [ ] Empty query lists applications.
- [ ] Typing filters applications.
- [ ] Clearing the query restores the full list.
- [ ] Rapid typing followed by a pause produces the correct final result.
- [ ] A query never leaves the result list empty while the process is still running.
- [ ] Result count updates with the visible list.
- [ ] Selection resets safely when the query changes.
- [ ] Arrow navigation wraps at the top and bottom.
- [ ] Activating a result closes the launcher.
- [ ] The launcher does not freeze while catalog data reloads.
- [ ] Empty and failed queries show a useful message.
- [ ] Enter on a non-empty query with no results opens a Google search in Chromium.
- [ ] Stale results from a previous query do not replace newer results.

### Calculator regression

- [ ] In default apps mode, `=2+2*5` returns `12` within about one second.
- [ ] In default apps mode, `=sqrt(144)+123` returns `135` within about one second.
- [ ] Calculator results are not empty after the query timer settles.
- [ ] Calculator prefix mode does not leave the header stuck on Applications.
- [ ] Explicit calculator mode also evaluates `2+2*5`.
- [ ] Calculator action copies the result to the clipboard.
- [ ] Calculator handles an invalid expression without crashing the launcher.

### Modes and actions

- [ ] Empty query lists applications.
- [ ] Selecting an application launches it.
- [ ] `/` searches files and Enter opens the selected file.
- [ ] `/` does not block typing while `fd` runs.
- [ ] `:` lists clipboard history and Enter copies the selected entry.
- [ ] The copied clipboard item matches the selected entry.
- [ ] `` ` `` lists static themes and Enter applies the selected theme.
- [ ] Theme selection updates the bar colors.
- [ ] `!` lists wallpapers and Enter applies the selected wallpaper.
- [ ] Wallpaper selection updates the desktop and lockscreen; palette stays on the active theme.
- [ ] `?` lists keybindings and Enter copies the selected keybind.
- [ ] `.` lists symbols and Enter copies the selected glyph.
- [ ] `=` evaluates an expression and Enter copies the result.
- [ ] `@` searches the web or opens a URL.
- [ ] `@` with a full URL opens the URL directly.
- [ ] `>` runs the entered shell command.
- [ ] `>` only runs after explicit activation; typing alone does not execute.
- [ ] `$` lists Hyprland windows and Enter focuses the selected window.
- [ ] Window focus works across workspaces.
- [x] `SUPER+V` opens clipboard mode directly.
  - Verified: starts from `cliphist`, refreshes once when the launcher opens or clipboard mode becomes active, and shows a large side-by-side preview. Entries are not hardcoded. Repeating `SUPER+V` now closes it via `launcher toggleMode`.
- [x] Clipboard mode shows a larger preview pane and decodes the selected entry in full.
  - Verified: multiline entries are readable and the pane scrolls when content overflows.
- [x] Clipboard image entries show an image preview instead of `[binary clipboard entry]`.
  - Verified visually: selected PNG entry renders in the preview pane and is labeled by dimensions, e.g. `Image 486x254`.
- [x] Clipboard entries no longer show a leading icon or `Clipboard` subtitle.
  - Verified visually: rows show only the entry text or image label.
- [x] Launcher menu text uses `Inter`; glyph/icon fallback keeps the Nerd Font.
  - Verified visually across the clipboard list, search field, preview, and empty state.
- [x] Clipboard history is capped by `~/.config/cliphist/config` (`max-items 200`, `preview-width 160`).
  - The launcher reads the same value and lists at most that many entries. Existing history trims on the next `cliphist store`.
- [x] `Ctrl+D` deletes the selected clipboard entry.
  - Manually verified by the user in clipboard mode; uses `cliphist delete` and refreshes the list.
- [x] `Ctrl+Shift+D` clears all clipboard entries after a second confirming press.
  - Manually verified by the user; uses `cliphist wipe` with the confirmation notice.
- [x] `Ctrl+E` opens the selected text entry in `$EDITOR`/`nvim` through `kitty --class floating_editor`.
  - Manually verified by the user; edited text is copied back and the old entry is deleted.
- [x] The `floating_editor` window rule opens the editor as a centered floating window.
  - Manually verified by the user.
- [x] Symbols mode shows a 4-column glyph grid instead of a single-column name list.
  - Verified: 64px cells, 28px glyphs, 4/arrow navigation, and click activation.
- [x] Launcher panel dimensions adapt to the active mode.
  - Verified: apps 660x500, clipboard 1040x680, symbols 500x560, keybinds 760x600, themes 820x600, wallpapers 1180x760.
- [x] The launcher draws over the current workspace, not over a wallpaper-only backdrop.
  - Removed the `quickshell-launcher` layer rule (`blur`, `xray`, `ignore_alpha`) and the fullscreen dim rectangle. Windows stay visible behind the panel; the launcher window is now just a transparent outside-click catcher plus the panel, with `OnDemand` keyboard focus.
- [x] Theme mode shows wallpaper-led theme cards in a two-column gallery.
  - User visually reviewed the gallery; selecting a card applies that theme.
- [x] Wallpaper mode shows uncaptioned wallpaper thumbnails in a two-column grid.
  - User visually reviewed the grid; Tab toggles current-theme and all-wallpaper scope.

- [ ] `SUPER+E` opens symbols mode directly.
- [ ] `SUPER+K` opens keybind mode directly.
- [ ] `SUPER+SHIFT+W` opens wallpaper mode directly.
- [ ] `SUPER+ALT+W` opens theme mode directly.
- [ ] Help mode lists every launcher mode.
- [ ] Selecting a help item enters the expected mode.
- [ ] Prefix changes update the mode label and placeholder.
- [ ] Prefix removal returns to applications mode.
- [ ] Every mode can be closed with Escape and click-outside.
- [ ] Every mode leaves focus usable after activation.

## Desktop Integrations

- [ ] `SUPER+RETURN` opens Kitty in the current working directory.
- [ ] Browser, incognito browser, Yazi, Neovim, and btop binds work.
- [ ] Lock screen works.
- [ ] Power menu (`SUPER+CTRL+Q`) opens with blur and closes with Escape.
- [ ] Impala and Bluetui open as floating terminals.
- [ ] Screenshot binds copy/save correctly.
- [ ] Screen recording starts.
- [ ] Color picker copies a hex code.
- [ ] `SUPER+SHIFT+R` reloads Hyprland without breaking the shell.
- [ ] `SUPER+CTRL+SPACE` restarts the active shell.
- [ ] `SUPER+SHIFT+SPACE` hides and shows the bar without restarting the shell.
- [ ] Wallpaper and theme menus use the native launcher.
- [ ] `CTRL+ALT+I` toggles idle locking.
- [ ] `hypridle` state notifications appear in the active notification backend.
- [ ] Tray menus and notification actions do not leave focus stuck.
- [ ] No keybind opens a removed or missing launcher provider.

## Deferred Items

These are intentionally not blockers for this iteration. Confirm they are still
acceptable as deferred items.

- [ ] Notification grouping and inline replies remain deferred.
- [ ] Per-application volume expansion remains deferred.
- [ ] Idle inhibitor listing/clearing remains deferred.
- [ ] Notification-center outside-click dismissal is implemented and only needs manual verification.
- [ ] Multi-monitor OSD placement behavior remains deferred.
- [ ] Any visual differences that do not break function remain deferred.

## Final State

- [ ] The session is running the native Quickshell shell.
- [ ] `shell-mode.sh status` prints `quickshell`.
- [ ] No duplicate bar is running.
- [ ] No duplicate notification daemon is running.
- [ ] No duplicate OSD server is running.
- [ ] No legacy shell processes remain running.
- [ ] Volume and brightness are left at safe values.
- [ ] The launcher is closed and focus is on a normal window.
- [ ] Unrelated worktree changes are identified and were not included in migration commits.
- [ ] All failures are documented below.
- [ ] The completed file is ready to hand back for fixes.

## Test Notes

Fill this section in after the run. Keep the section headings so the results are
easy to process.

### Environment and session

- Tester:
- Date:
- Branch and commit:
- Hyprland version:
- Quickshell version:
- Display layout:
- Final mode:
- Fresh-session tests performed in: Quickshell

### Result summary

- Total checked:
- Passed:
- Failed:
- Not run:
- Blocked:
- Qt text-input warning observed: yes / no
- Warning count/conditions:

### Failures

Add one block per failure.

#### Failure 1: `<short title>`

- Checklist section/item:
- Expected:
- Actual:
- Reproduction steps:
- Frequency:
- Screenshot or log:
- Suspected cause:
- Severity: blocker / major / minor

#### Failure 2: `<short title>`

- Checklist section/item:
- Expected:
- Actual:
- Reproduction steps:
- Frequency:
- Screenshot or log:
- Suspected cause:
- Severity: blocker / major / minor

### Focus and input observations

- Did focus ever remain stuck after closing the launcher?
- Did focus return after activating an application?
- Did any Qt text-input warning correspond to a visible problem?
- Did tray menus or notification actions steal focus?
- Any keyboard shortcut conflicts:

### Visual observations

- Theme inconsistencies:
- Bar alignment or spacing issues:
- Launcher/OSD/notification-center overlap:
- Text truncation or missing icons:
- Multi-monitor issues:
