#!/usr/bin/env bash
set -euo pipefail

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
NVIDIA_LUA="$CONFIG_DIR/nvidia.lua"

# Nothing to do unless an NVIDIA GPU is present.
if ! lspci | grep -iE 'vga|3d' | grep -iq nvidia; then
    exit 0
fi

# hl.env() must run while the Lua config is being loaded. Enable the
# commented-out entries in nvidia.lua and reload once; later runs are no-ops.
if [ ! -f "$NVIDIA_LUA" ]; then
    exit 0
fi

if grep -q '^hl\.env("LIBVA_DRIVER_NAME"' "$NVIDIA_LUA"; then
    exit 0
fi

echo "NVIDIA detected. Enabling Hyprland NVIDIA environment..."
sed -i 's/^-- \(hl\.env(\)/\1/' "$NVIDIA_LUA"
hyprctl reload >/dev/null 2>&1 || true
