#!/usr/bin/env bash
# Animated scroll reordering for clock & calendar inside clock_widget
# Only runs when all 3 (clock, date, calendar) are expanded (show_clock=true && show_cal=true)

EWW_CFG="$HOME/.config/eww"
STATE_FILE="$EWW_CFG/widget_state.json"

target="$1" # clock | date
dir="$2"    # up | down

# Check if both show_clock and show_cal are true
sc=$(timeout -s KILL 1 eww -c "$EWW_CFG" get show_clock 2>/dev/null)
scal=$(timeout -s KILL 1 eww -c "$EWW_CFG" get show_cal 2>/dev/null)
[ "$sc" != "true" ] || [ "$scal" != "true" ] && exit 0

cur_pos=$(timeout -s KILL 1 eww -c "$EWW_CFG" get clock_pos 2>/dev/null || echo 0)
cur_above=$(timeout -s KILL 1 eww -c "$EWW_CFG" get cal_above 2>/dev/null || echo false)

if [ "$target" = "clock" ]; then
  if [ "$dir" = "down" ]; then
    new_pos=$(( (cur_pos + 1) % 3 ))
  else
    new_pos=$(( (cur_pos + 2) % 3 ))
  fi
  [ "$new_pos" = "$cur_pos" ] && exit 0
  "$EWW_CFG/scripts/state.sh" set clock_pos "$new_pos"
  eww -c "$EWW_CFG" update clock_switching=true >/dev/null 2>&1
  sleep 0.14
  eww -c "$EWW_CFG" update clock_pos="$new_pos" clock_switching=false >/dev/null 2>&1
elif [ "$target" = "date" ]; then
  if [ "$dir" = "up" ]; then
    new_above="true"
  else
    new_above="false"
  fi
  [ "$new_above" = "$cur_above" ] && exit 0
  "$EWW_CFG/scripts/state.sh" set cal_above "$new_above"
  eww -c "$EWW_CFG" update clock_switching=true >/dev/null 2>&1
  sleep 0.14
  eww -c "$EWW_CFG" update cal_above="$new_above" clock_switching=false >/dev/null 2>&1
fi
