#!/usr/bin/env bash
set -u

POWER_FILE="/sys/class/power_supply/ACAD/online"

switch_refresh_rate() {
    local online
    online=$(cat "$POWER_FILE") || return

    if [[ "$online" == "1" ]]; then
        hyprctl eval 'hl.monitor({
            output = "eDP-1",
            mode = "1920x1080@144",
            position = "0x0",
            scale = 1
        })'
    else
        hyprctl eval 'hl.monitor({
            output = "eDP-1",
            mode = "1920x1080@60",
            position = "0x0",
            scale = 1
        })'
    fi
}

# Apply the correct mode at startup.
switch_refresh_rate

# Listen for power-supply events without polling.
udevadm monitor --kernel --property \
    --subsystem-match=power_supply |
while IFS= read -r line; do
    if [[ "$line" == "POWER_SUPPLY_NAME=ACAD" ]]; then
        # Wait for the rest of the event, then read current state.
        while IFS= read -r line; do
            [[ -z "$line" ]] && break
        done
        switch_refresh_rate
    fi
done
