#!/bin/bash

# Ensure TARGET_CLASS matches exactly what 'hyprctl clients' showed
TARGET_CLASS="spotify"
EXEC_CMD="spotify"

# Find the window's unique address
ADDRESS=$(hyprctl clients -j | jq -r ".[] | select(.class == \"$TARGET_CLASS\") | .address" | head -n 1)

if [ -z "$ADDRESS" ]; then
    # If not running, start it
    $EXEC_CMD &
else
    # 1. Focus it
    hyprctl dispatch "hl.dsp.focus({ window = \"address:$ADDRESS\" })"

    # 2. Maximize it (mode "maximized" keeps the bar visible)
    hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })'
fi
