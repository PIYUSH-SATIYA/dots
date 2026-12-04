# 03 — Notifications: remove the duplicate pipeline

Goal: one banner and (optionally) one sound when an agent needs permission/input
or finishes. Current setup has **three** possible sources.

## Current flow

```
OpenCode 2.4.3
├── native attention (cli.json)                  ← KEEP
│     permission / question / done / error / subagent_done
│     banner: only when the terminal is not focused
│     sound:  always, embedded in the binary
│         │ OSC 99
│         ▼
│     kitty ──D-Bus──► Quickshell (banner + history, silent)
│
├── @mohak34/opencode-notifier plugin             ← REMOVE
│     banner via notify-send ──► Quickshell       (second banner)
│     sound via WAV ────────────► speakers        (second sound)
│
└── kitty notify_on_cmd_finish                    ← KEEP (different case)
      fires when a command exits, not per agent turn
```

Quickshell is the single `org.freedesktop.Notifications` daemon (verified:
the bus name is owned by a quickshell child process). It renders banners and
keeps history; it does not play sounds. DND only hides banners, it does not mute
the sender's sound.

## What is verified vs assumed

| Claim | Status |
| --- | --- |
| OpenCode 2.4.3 has native `attention.notifications`, `.sound`, `.volume`, `.sounds.*` | **verified** against `https://opencode.ai/v2/cli.json` |
| Native covers permission, question, done, error, subagent done | **verified** from the built-in notification events (subagent read the binary) |
| Native banner only when the terminal is blurred; sound always | **verified** from the binary's notification calls |
| `/settings` → Alerts can toggle notifications and sound at runtime | **verified** by the subagent; this is the clean "banner only" switch |
| Native emits OSC 99, kitty converts it to a desktop notification | **high confidence**, not observed live |
| Plugin currently loads and duplicates | **verified** from `~/.local/share/opencode/log/opencode.log` and `opencode.json` |
| `notify_on_cmd_finish_slow_duration` / `_duration` exist | **false** — not in kitty 0.51.1 docs; only an inline duration is supported |

## Findings

| # | Issue | Evidence | Fix |
| --- | --- | --- | --- |
| 1 | Native + plugin both alert for the same event | `cli.json` has `attention`; `opencode.json:46-48` loads the plugin; log shows `role=server` load | delete the `plugins` array |
| 2 | Plugin's server half only handles `command` events, which are disabled | `opencode-notifier.json` `command.enabled:false`; log `role=server` | delete plugin + state file |
| 3 | macOS leftovers in plugin config | `notificationSystem:"osascript"`, `enableOnDesktop:false` | irrelevant after removal |
| 4 | Plugin messages drop the session title | `showSessionTitle:false` but messages contain `{sessionTitle}` | irrelevant after removal |
| 5 | kitty ignores the two "duration" options | `kitty/custom.conf:26,29`; docs show `notify_on_cmd_finish <mode> [seconds] [action]` | replace with one line: `notify_on_cmd_finish unfocused 10 notify` |
| 6 | kitty does not fire per agent turn | interactive `opencode` stays running; only `opencode run` exits | keep it for long commands and `opencode run` |
| 7 | DND does not mute sound | `NotificationHub.qml` only filters toasts | use `/settings` → Alerts → Sounds for banner-only |
| 8 | Native sound plays even when focused | binary passes `sound:{when:"always"}` | accept, or keep the plugin only if per-focus sound control matters |
| 9 | Duplicate `shell_integration` and `enable_audio_bell` lines | `kitty/kitty.conf:22,63` and `:50,53` | cosmetic cleanup |

## Recommended final state

1. **Remove** the plugin from `opencode/opencode.json`:

   ```json
   "plugins": ["@mohak34/opencode-notifier@latest"]
   ```

2. **Keep** native attention in `opencode/cli.json`:

   ```json
   "attention": { "notifications": true, "sound": true, "volume": 0.8 }
   ```

   Optionally point `attention.sounds.*` at the existing WAVs after moving them
   to `opencode/sounds/` with absolute paths. If a file is missing, OpenCode
   falls back to its embedded sound.

3. **Delete** `opencode/opencode-notifier.json`, the state file, and
   `opencode/plugins/notif-sounds/` (after moving the WAVs if you want them).

4. **Fix kitty** in `kitty/custom.conf`:

   ```conf
   notify_on_cmd_finish unfocused 10 notify
   ```

   This sends one banner for a command that ran at least 10 s in an unfocused
   window, and does not clear the previous one.

5. **Leave Quickshell alone.** It is the daemon; adding sound there would
   double the native sound.

## Toggling sound (your requirement)

- **Banner + sound:** `/settings` → **Alerts** → Sounds on.
- **Banner only:** `/settings` → **Alerts** → Sounds off.
- **Everything quiet:** Notifications off in the same panel.
- **DND (`SUPER+ALT+Comma`)** hides banners only; do not treat it as mute.

A one-key "toggle sound" would need a small script that flips
`attention.sound` in `cli.json` and reloads OpenCode. That is custom tooling, not
a native feature; `/settings` is the better default unless you toggle it often.

## Net result

One banner per agent event, one sound per event, no duplicate plugin, no extra
package. kitty remains useful for non-agent long commands. Quickshell remains
the only notification daemon.
