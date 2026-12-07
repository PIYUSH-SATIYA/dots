# 03 — Notifications: one banner, one sound

Goal: one banner and one sound when an agent needs permission/input or finishes.
The old setup had **three** possible sources; the duplicate plugin pipeline has
been removed.

## Final flow

```
OpenCode 2.4.3
├── native attention (cli.json)                  ← ONLY agent alerts
│     permission / question / done / error / subagent_done
│     banner: only when the terminal is not focused
│     sound:  always, embedded in the binary
│         │ OSC 99
│         ▼
│     kitty ──D-Bus──► Quickshell (banner + history, silent)
│
├── @mohak34/opencode-notifier plugin            ← REMOVED 2026-12-05
│     (was: second banner via notify-send + second WAV sound)
│
└── kitty notify_on_cmd_finish                   ← KEEP (different case)
      fires when a command exits, not per agent turn
```

Quickshell is the single `org.freedesktop.Notifications` daemon (verified: the
bus name is owned by a quickshell child process). It renders banners and keeps
history; it does not play sounds.

DND (`NotificationHub.dnd`) now hides banners **and** mutes OpenCode's own audio
stream through `quickshell/scripts/dnd-audio.sh`. It does not touch other apps,
so music keeps playing.

## 2026-12-07 — duplicate banners with two TUIs

The 2026-12-05 cleanup removed the old plugin, but duplicates came back for a
different reason: OpenCode starts one attention notifier **per TUI client**.
Two TUIs connected to the same server (pids 6731 and 131346 on this machine)
both receive server-wide events such as `permission.asked` and
`session.execution.succeeded`. Each client checks **its own** terminal focus:

- focused TUI: `when: "blurred"` suppresses the banner;
- blurred TUI: `renderer.triggerNotification` emits OSC 99 → kitty → Quickshell.

So with two TUIs, both blurred on another workspace, both emit → two identical
D-Bus `Notify` calls (measured 28 ms apart); with one TUI focused, only the
other emits → one banner. That is why the count changed with focus, and why the
old plugin was not the cause this time.

Fix: `quickshell/services/NotificationHub.qml` keeps a 1.5 s cache keyed on
`appName + summary + body`. The first notification is toasted and tracked; an
identical second one is left untracked, so Quickshell's notification server
closes and deletes it as soon as `Notify` returns (the duplicate
`NotificationClosed(reason=2)` is visible on D-Bus). Verified with two
identical `notify-send` calls and with the real two-TUI permission path. The
dedupe lives in Quickshell's notification handler, so it also covers other
clients that double-send.

Remaining caveat: each TUI plays its own sound before Quickshell sees the
notification, so two running TUIs can still play two near-simultaneous sounds.
Closing one TUI is the only way to guarantee one sound.

## What is verified vs assumed

| Claim | Status |
| --- | --- |
| OpenCode 2.4.3 has native `attention.notifications`, `.sound`, `.volume`, `.sounds.*` | **verified** against `https://opencode.ai/v2/cli.json` |
| Native covers permission, question, done, error, subagent done | **verified** from the built-in notification events (subagent read the binary) |
| Native banner only when the terminal is blurred; sound always | **verified** from the binary's notification calls |
| `/settings` → Alerts can toggle notifications and sound at runtime | **verified** by the subagent; this is the clean "banner only" switch |
| Native emits OSC 99, kitty converts it to a desktop notification | **high confidence**, not observed live |
| Plugin duplicated alerts | **verified** from `~/.local/share/opencode/log/opencode.log`; plugin now gone |
| `notify_on_cmd_finish_slow_duration` / `_duration` exist | **false** — not in kitty 0.51.1 docs; only an inline duration is supported |
| OpenCode owns a persistent PipeWire sink-input named `opencode` | **verified** with `pactl list sink-inputs`; muting it mutes only agent sounds |

## Findings and resolution

| # | Issue | Resolution |
| --- | --- | --- |
| 1 | Native + plugin both alerted for the same event | `plugins` array deleted from `opencode/opencode.json` |
| 2 | Plugin's server half only handled disabled `command` events | plugin config and state file deleted |
| 3 | macOS leftovers in plugin config (`osascript`) | gone with the plugin |
| 4 | Plugin messages dropped the session title | gone with the plugin |
| 5 | kitty ignored the two "duration" options | replaced with `notify_on_cmd_finish unfocused 10 notify` |
| 6 | kitty does not fire per agent turn | kept for long commands and `opencode run` only |
| 7 | DND did not mute sound | DND now mutes the `opencode` sink-input |
| 8 | Native sound plays even when focused | accepted; use `/settings` → Alerts to silence |
| 9 | Duplicate `shell_integration` / `enable_audio_bell` lines | consolidated in `kitty/kitty.conf` |
| 10 | `cursor_unfocused` is not a kitty option (silently ignored) | changed to `cursor_shape_unfocused hollow` |

## Implemented state (2026-12-05)

1. **Removed** the plugin from `opencode/opencode.json`.

2. **Kept** native attention in `opencode/cli.json`:

   ```json
   "attention": { "notifications": true, "sound": true, "volume": 1 }
   ```

   Native embedded sounds are used; no custom WAVs.

3. **Deleted** `opencode/opencode-notifier.json`,
   `opencode/opencode-notifier-state.json`, and `opencode/plugins/notif-sounds/`
   (all six WAVs).

4. **Fixed kitty** in `kitty/custom.conf`:

   ```conf
   notify_on_cmd_finish unfocused 10 notify
   ```

   One banner for a command that ran at least 10 s in an unfocused window.

5. **Quickshell remains the only daemon.** `quickshell/scripts/dnd-audio.sh`
   mutes/unmutes only streams whose `application.name` is `opencode`.

## Resulting behavior

| Event | Banner | Sound | Condition |
| --- | --- | --- | --- |
| OpenCode permission / question / done / error / subagent done | yes | yes | banner only when kitty is unfocused; sound always |
| Long command in kitty | yes | no | unfocused window, command ran >= 10 s |
| `notify-send` from any app | yes | no | Quickshell renders one banner |
| Any of the above while DND is on | no | no (OpenCode) | DND hides banners and mutes the `opencode` stream |

## Toggling sound

- **Banner + sound:** `/settings` → **Alerts** → Sounds on.
- **Banner only:** `/settings` → **Alerts** → Sounds off.
- **Everything quiet:** Notifications off in the same panel.
- **DND (`SUPER+ALT+Comma`):** hides banners and mutes OpenCode's sound.

## DND caveat

The mute is applied to the currently live `opencode` sink-input. Quickshell
unmutes it on startup and on DND off, so a crash while DND is on is recovered on
the next Quickshell start. If the OpenCode process is restarted *while DND is
on*, its new audio stream may start unmuted; toggle DND off/on to reapply.

## Net result

One banner per agent event (deduped at Quickshell when several TUIs are open),
one sound per event *per TUI*, no duplicate plugin, no extra package. kitty
remains useful for non-agent long commands. Quickshell remains the only
notification daemon.
