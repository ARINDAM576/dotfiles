#!/usr/bin/env bash
# Auto-hide eww docks when the active Hyprland workspace has tiled windows.
# Floating windows and layers are ignored (widgets remain visible).

EWW_CFG="$HOME/.config/eww"
PREV_STATE=""
RESTORE_PID=""

exec 9>/tmp/eww_hypr_watch.lock
flock -n 9 || exit 0

update_visibility() {
  local ws tiled next_state
  ws=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // empty')
  [ -z "$ws" ] && return

  tiled=$(hyprctl clients -j 2>/dev/null | jq -r --argjson ws "$ws" \
    '[.[] | select(.workspace.id == $ws and .floating == false and .mapped == true)] | length')

  if [ "${tiled:-0}" -eq 0 ]; then
    next_state="shown"
  else
    next_state="hidden"
  fi

  [ "$next_state" = "$PREV_STATE" ] && return
  PREV_STATE="$next_state"

  [ -n "$RESTORE_PID" ] && kill "$RESTORE_PID" 2>/dev/null || true

  local panels first_panel
  panels=$(cat "$EWW_CFG/active_panels.txt" 2>/dev/null)
  [ -z "$panels" ] && panels="panel_1 panel_2"
  first_panel="${panels%% *}"

  if [ "$next_state" = "shown" ]; then
    timeout -s KILL 3 eww -c "$EWW_CFG" update panels_visible=true panel_fading=false >/dev/null 2>&1
    hyprctl eval 'hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 16, bezier = "easeOutQuart" }); hl.layer_rule({ name = "eww-fade", animation = "fade", match = { namespace = "^eww-panel$" }, blur = true, ignore_alpha = 0.1 })' >/dev/null 2>&1
    if ! timeout -s KILL 3 eww -c "$EWW_CFG" active-windows 2>/dev/null | grep -q "$first_panel"; then
      timeout -s KILL 3 eww -c "$EWW_CFG" open-many --no-daemonize $panels >/dev/null 2>&1
    fi
    (sleep 1.7 && hyprctl eval 'hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 3, bezier = "easeOutQuart" })' >/dev/null 2>&1) &
    RESTORE_PID=$!
  else
    pkill -f 'yad.*eww-notes-editor' >/dev/null 2>&1 || true
    timeout -s KILL 3 eww -c "$EWW_CFG" update panels_visible=false panel_fading=true notes_editing=false >/dev/null 2>&1
    hyprctl eval 'hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 4, bezier = "md3_accel" }); hl.layer_rule({ name = "eww-fade", animation = "fade", match = { namespace = "^eww-panel$" }, blur = false, ignore_alpha = 0.1 })' >/dev/null 2>&1
    timeout -s KILL 3 eww -c "$EWW_CFG" close $panels >/dev/null 2>&1
    (sleep 0.5 && hyprctl eval 'hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2, bezier = "md3_accel" })' >/dev/null 2>&1) &
    RESTORE_PID=$!
  fi
}

"$EWW_CFG/scripts/state.sh" restore
update_visibility

SOCK="${XDG_RUNTIME_DIR}/hypr/${HYPRLAND_INSTANCE_SIGNATURE}/.socket2.sock"
if [ -S "$SOCK" ]; then
  socat -U - "UNIX-CONNECT:${SOCK}" | while read -r line; do
    case "$line" in
      workspacev2*|openwindow*|closewindow*|changefloatingmode*|movewindowv2*)
        update_visibility
        ;;
    esac
  done
fi
