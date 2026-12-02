#!/usr/bin/env bash
set -euo pipefail

# Two toggleable Hyprland effect profiles.
#
#   potato    For low-end machines, safe to leave on permanently:
#               - window-move and workspace-switch animations off
#               - manual resize + window-drag animations off
#               - wobble and motion blur off
#               - xray blur on everywhere except kitty and the magic scratchpad
#
#   gamemode  For gaming, maximum compositor throughput:
#               - all animations off
#               - wobble, blur, motion blur and shadows off
#               - rounding and gaps removed
#               - manual resize + window-drag animations off
#               - xray forced on for every window (for when blur is re-enabled)
#
# The active profile is stored under $XDG_STATE_HOME and re-applied at boot
# by `effect-profiles.sh boot` from the Hyprland start hook.

MODE="${1:-}"

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hypr"
STATE_FILE="$STATE_DIR/effect-profile"

usage() {
    echo "usage: $0 {potato|gamemode|boot}" >&2
}

read_opt() {
    hyprctl getoption "$1" -j |
        jq -r 'if .bool != null then .bool elif .int != null then .int else .float end'
}

current_mode() {
    local animations resizes
    animations=$(read_opt animations:enabled)
    resizes=$(read_opt misc:animate_manual_resizes)

    if [ "$animations" = "false" ]; then
        echo gamemode
    elif [ "$resizes" = "false" ]; then
        echo potato
    else
        echo normal
    fi
}

saved_mode() {
    [ -r "$STATE_FILE" ] && cat "$STATE_FILE" || true
}

save_mode() {
    mkdir -p "$STATE_DIR"
    printf '%s\n' "$1" > "$STATE_FILE"
}

clear_mode() {
    rm -f "$STATE_FILE"
}

notify() {
    hyprctl notify 1 3000 "$1" "$2" >/dev/null 2>&1 || true
}

restore() {
    hyprctl reload >/dev/null 2>&1 || true
    sleep 0.25
}

apply_potato() {
    hyprctl repl 'hl.config({
        decoration = {
            wobble = { enabled = false },
            motion_blur = { enabled = false },
            blur = { xray = true },
        },
        misc = {
            animate_manual_resizes = false,
            animate_mouse_windowdragging = false,
        },
    })
    hl.animation({ leaf = "windowsMove", enabled = false })
    hl.animation({ leaf = "workspaces",  enabled = false })' >/dev/null
}

apply_gamemode() {
    hyprctl repl 'hl.config({
        animations = { enabled = false },
        general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
        decoration = {
            rounding = 0,
            shadow = { enabled = false },
            blur = { enabled = false, xray = true },
            motion_blur = { enabled = false },
            wobble = { enabled = false },
        },
        misc = {
            animate_manual_resizes = false,
            animate_mouse_windowdragging = false,
        },
    })
    -- Override the kitty / scratchpad xray=0 rules so xray is on for all.
    hl.window_rule({ name = "gamemode-xray-all", match = { class = ".*" }, xray = 1 })' >/dev/null
}

case "$MODE" in
    potato|gamemode)
        # Pressing the active profile's key again returns to the normal config.
        if [ "$(current_mode)" = "$MODE" ]; then
            restore
            clear_mode
            notify "rgb(89b4fa)" "$([ "$MODE" = potato ] && echo 'Potato Mode' || echo 'Gamemode') [OFF]"
            exit 0
        fi

        # Always start from the configured baseline so switching between the
        # two profiles cannot leave stale overrides behind.
        restore
        if [ "$MODE" = "potato" ]; then
            apply_potato
            notify "rgb(a6e3a1)" "Potato Mode [ON]"
        else
            apply_gamemode
            notify "rgb(fab387)" "Gamemode [ON]"
        fi
        save_mode "$MODE"
        ;;
    boot)
        MODE=$(saved_mode)
        case "$MODE" in
            potato)
                apply_potato
                notify "rgb(a6e3a1)" "Potato Mode [ON]"
                ;;
            gamemode)
                apply_gamemode
                notify "rgb(fab387)" "Gamemode [ON]"
                ;;
        esac
        ;;
    *)
        usage
        exit 2
        ;;
esac
