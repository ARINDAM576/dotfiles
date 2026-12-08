#!/usr/bin/env bash
# Rofi Panel & Widget Layout Manager for Eww
# Saves to ~/.config/eww/layout.json and regenerates ~/.config/eww/layout.yuck

THEME="$HOME/.config/rofi/panel-menu.rasi"
LAYOUT_JSON="$HOME/.config/eww/layout.json"
BACKUP_JSON="/tmp/eww_layout_backup.json"
APPLY_PY="$HOME/.config/eww/scripts/apply_layout.py"
SENSORS_CONF="$HOME/.config/eww/scripts/sensors.conf"

cp "$LAYOUT_JSON" "$BACKUP_JSON" 2>/dev/null || true

discard_and_quit() {
  [ -f "$BACKUP_JSON" ] && cp "$BACKUP_JSON" "$LAYOUT_JSON"
  rm -f "$BACKUP_JSON"
  exit 0
}

reset_session() {
  [ -f "$BACKUP_JSON" ] && cp "$BACKUP_JSON" "$LAYOUT_JSON"
}

apply_and_reload() {
  rm -f "$BACKUP_JSON"
  python3 "$APPLY_PY" --apply
  exit 0
}

rofi_pick() {
  local prompt="$1" mesg="$2" row="$3"
  shift 3
  local args=(-dmenu -markup-rows -p "$prompt" -theme "$THEME" -selected-row "$row"
    -kb-cancel "Escape"
    -kb-custom-1 "Alt+Up"
    -kb-custom-2 "Alt+Down"
    -kb-custom-3 "q"
    -kb-custom-4 "r")
  [ -n "$mesg" ] && args+=(-mesg "$mesg")
  printf '%s\n' "$@" | rofi "${args[@]}"
}

LEGEND="<span foreground='#a6e3a1'>●</span> active   <span foreground='#fab387'>●</span> modified"

widget_menu() {
  local panel_idx="$1" panel_name="$2" row=1
  while true; do
    local lines=("󰌍  Back")
    mapfile -t wlines < <(python3 - "$LAYOUT_JSON" "$BACKUP_JSON" "$panel_idx" << 'EOF'
import json, sys, html
ICONS = {"clock": "󰥔", "sysmon": "󰍛", "weather": "󰖐", "music": "󰎈", "notes": "󰠮"}
ALL = ["clock", "sysmon", "weather", "music", "notes"]
cur = json.load(open(sys.argv[1]))["panels"][int(sys.argv[3])]["widgets"]
orig = json.load(open(sys.argv[2]))["panels"][int(sys.argv[3])]["widgets"]
ordered = list(cur) + [w for w in ALL if w not in cur]
for w in ordered:
    in_cur = w in cur
    in_orig = w in orig
    changed = (in_cur != in_orig) or (in_cur and in_orig and cur.index(w) != orig.index(w))
    chk = "[✓]" if in_cur else "[ ]"
    left = html.escape(f"{ICONS.get(w, '•')}  {w}")
    pad = " " * max(1, 61 - len(f"{ICONS.get(w, '•')}  {w}") - len(chk))
    if changed:
        col = "#fab387"
    elif in_cur:
        col = "#a6e3a1"
    else:
        col = "#a6adc8"
    print(f"{left}{pad}<span foreground='{col}'>{html.escape(chk)}</span>")
EOF
)
    lines+=("${wlines[@]}")

    local out rc
    out=$(rofi_pick "󰒺 $panel_name Widgets" "↵ toggle   Alt+⇅ reorder   r apply/reload                         q reset   Esc back&#10;$LEGEND" "$row" "${lines[@]}")
    rc=$?

    [ "$rc" -eq 1 ] && return 0
    if [ "$rc" -eq 12 ]; then reset_session; continue; fi
    [ "$rc" -eq 13 ] && apply_and_reload
    [ "$rc" -ne 0 ] && [ "$rc" -ne 10 ] && [ "$rc" -ne 11 ] && continue
    [[ "$out" == *"Back"* ]] && [ "$rc" -eq 0 ] && return 0

    local wname
    wname=$(echo "$out" | sed 's/<[^>]*>//g' | awk '{print $2}')
    [ -z "$wname" ] || [ "$wname" = "Back" ] && continue

    row=$(python3 - "$LAYOUT_JSON" "$panel_idx" "$wname" "$rc" << 'EOF'
import json, sys
path, idx, wname, rc = sys.argv[1], int(sys.argv[2]), sys.argv[3], int(sys.argv[4])
ALL = ["clock", "sysmon", "weather", "music", "notes"]
data = json.load(open(path))
active = data["panels"][idx]["widgets"]
ordered = list(active) + [w for w in ALL if w not in active]
pos = ordered.index(wname) if wname in ordered else 0

if rc == 0:
    if wname in active:
        active.remove(wname)
    else:
        active.append(wname)
    new_pos = pos
elif rc == 10 and pos > 0:
    ordered[pos - 1], ordered[pos] = ordered[pos], ordered[pos - 1]
    active = [w for w in ordered if w in active]
    new_pos = pos - 1
elif rc == 11 and pos < len(ordered) - 1:
    ordered[pos + 1], ordered[pos] = ordered[pos], ordered[pos + 1]
    active = [w for w in ordered if w in active]
    new_pos = pos + 1
else:
    new_pos = pos

data["panels"][idx]["widgets"] = active
json.dump(data, open(path, "w"), indent=2)
print(new_pos + 1)
EOF
)
  done
}

panel_menu() {
  local panel_idx="$1" row=1
  while true; do
    mapfile -t plines < <(python3 - "$LAYOUT_JSON" "$BACKUP_JSON" "$panel_idx" << 'EOF'
import json, sys, html
p = json.load(open(sys.argv[1]))["panels"][int(sys.argv[3])]
o = json.load(open(sys.argv[2]))["panels"][int(sys.argv[3])]

def fmt(label, val, changed, active_col="#a6e3a1"):
    pad = " " * max(1, 61 - len(label) - len(val))
    col = "#fab387" if changed else active_col
    return f"{html.escape(label)}{pad}<span foreground='{col}'>{html.escape(val)}</span>"

st = "ON" if p["enabled"] else "OFF"
wtxt = f"{len(p['widgets'])} active"
print(p["name"])
print(fmt("󰐃  Enabled", st, p["enabled"] != o["enabled"], "#a6e3a1" if p["enabled"] else "#a6adc8"))
print(fmt("󰆾  Position", p["anchor"], p["anchor"] != o["anchor"], "#a6adc8"))
print(fmt("󰘖  Width", p["width"], p["width"] != o["width"], "#a6adc8"))
print(fmt("󰒺  Widgets", wtxt, p["widgets"] != o["widgets"], "#a6adc8"))
EOF
)
    local pname="${plines[0]}"

    local choice rc
    choice=$(rofi_pick "󰍹 $pname" "↵ toggle/select   r apply/reload                                  q reset   Esc back&#10;$LEGEND" "$row" \
      "󰌍  Back" \
      "${plines[1]}" \
      "${plines[2]}" \
      "${plines[3]}" \
      "${plines[4]}")
    rc=$?

    [ "$rc" -eq 1 ] && return 0
    if [ "$rc" -eq 12 ]; then reset_session; continue; fi
    [ "$rc" -eq 13 ] && apply_and_reload
    [ "$rc" -ne 0 ] && continue

    case "$choice" in
      *"Back"*)
        return 0
        ;;
      *"Enabled"*)
        python3 - "$LAYOUT_JSON" "$panel_idx" << 'EOF'
import json, sys
p, i = sys.argv[1], int(sys.argv[2])
data = json.load(open(p))
data["panels"][i]["enabled"] = not data["panels"][i]["enabled"]
json.dump(data, open(p, "w"), indent=2)
EOF
        row=1
        ;;
      *"Position"*)
        local pos prc
        pos=$(rofi_pick "󰆾 $pname Position" "↵ set anchor   r apply/reload                                     q reset   Esc back" 1 \
          "󰌍  Back" \
          "top left" "top center" "top right" \
          "bottom left" "bottom center" "bottom right")
        prc=$?
        if [ "$prc" -eq 12 ]; then reset_session; row=2; continue; fi
        [ "$prc" -eq 13 ] && apply_and_reload
        if [ "$prc" -eq 0 ] && [[ "$pos" != *"Back"* ]] && [ -n "$pos" ]; then
          python3 - "$LAYOUT_JSON" "$panel_idx" "$pos" << 'EOF'
import json, sys
p, i, v = sys.argv[1], int(sys.argv[2]), sys.argv[3]
data = json.load(open(p))
data["panels"][i]["anchor"] = v
json.dump(data, open(p, "w"), indent=2)
EOF
        fi
        row=2
        ;;
      *"Width"*)
        local w wrc
        w=$(rofi_pick "󰘖 $pname Width" "↵ set width   r apply/reload                                      q reset   Esc back" 1 \
          "󰌍  Back" \
          "210px" "230px" "260px" "300px")
        wrc=$?
        if [ "$wrc" -eq 12 ]; then reset_session; row=3; continue; fi
        [ "$wrc" -eq 13 ] && apply_and_reload
        if [ "$wrc" -eq 0 ] && [[ "$w" != *"Back"* ]] && [ -n "$w" ]; then
          python3 - "$LAYOUT_JSON" "$panel_idx" "$w" << 'EOF'
import json, sys
p, i, v = sys.argv[1], int(sys.argv[2]), sys.argv[3]
data = json.load(open(p))
data["panels"][i]["width"] = v
json.dump(data, open(p, "w"), indent=2)
EOF
        fi
        row=3
        ;;
      *"Widgets"*)
        widget_menu "$panel_idx" "$pname"
        row=4
        ;;
    esac
  done
}

weather_city_menu() {
  local cur_city
  cur_city=$(sed -n 's/^EWW_WEATHER_CITY="\([^"]*\)".*/\1/p' "$SENSORS_CONF" 2>/dev/null)
  [ -z "$cur_city" ] && cur_city="Auto (IP)"
  local city rc
  city=$(printf '%s\n' "󰌍  Back" "Auto (IP)" | rofi -dmenu -p "󰖐 Weather City ($cur_city)" \
    -mesg "Type any city name and press Enter, or pick Auto (IP)" \
    -theme "$THEME" -theme-str 'inputbar { children: [ prompt, entry ]; }' \
    -kb-cancel "Escape")
  rc=$?
  [ "$rc" -ne 0 ] || [[ "$city" == *"Back"* ]] && return 0
  [ "$city" = "Auto (IP)" ] && city=""
  sed -i "s|^EWW_WEATHER_CITY=.*|EWW_WEATHER_CITY=\"${city}\"|" "$SENSORS_CONF"
  rm -f /tmp/eww_weather_cache.json
  timeout -s KILL 3 eww -c "$HOME/.config/eww" update weather_all="$("$HOME/.config/eww/scripts/weather.sh" json)" >/dev/null 2>&1
}

while true; do
  mapfile -t main_lines < <(python3 - "$LAYOUT_JSON" "$BACKUP_JSON" << 'EOF'
import json, sys, html
cur = json.load(open(sys.argv[1]))["panels"]
orig = json.load(open(sys.argv[2]))["panels"]
for p, o in zip(cur, orig):
    st = "ON" if p["enabled"] else "OFF"
    left = f"󰍹  {p['name']}"
    right = f"[{p['anchor']} · {p['width']}] {st}"
    changed = (p != o)
    col = "#fab387" if changed else ("#a6e3a1" if p["enabled"] else "#a6adc8")
    pad = " " * max(1, 61 - len(left) - len(right))
    print(f"{html.escape(left)}{pad}<span foreground='{col}'>{html.escape(right)}</span>")
EOF
)
  cur_wcity=$(sed -n 's/^EWW_WEATHER_CITY="\([^"]*\)".*/\1/p' "$SENSORS_CONF" 2>/dev/null)
  [ -z "$cur_wcity" ] && cur_wcity="Auto (IP)"
  w_left="󰖐  Weather City"
  w_pad=$(python3 -c "print(' ' * max(1, 61 - len('$w_left') - len('$cur_wcity')))")
  main_lines+=("${w_left}${w_pad}<span foreground='#89dceb'>${cur_wcity}</span>" "󰑐  Apply &amp; Reload" "󰅖  Discard &amp; Quit")

  sel=$(rofi_pick "󰕮 Widget Panels" " ⇅ move   ↵ open/select   r apply/reload              q reset   Esc discard &amp; quit&#10;$LEGEND" 0 "${main_lines[@]}")
  rc=$?

  [ "$rc" -eq 1 ] && discard_and_quit
  if [ "$rc" -eq 12 ]; then reset_session; continue; fi
  [ "$rc" -eq 13 ] && apply_and_reload
  [ "$rc" -ne 0 ] && continue

  case "$sel" in
    *"Panel 1"*)      panel_menu 0 ;;
    *"Panel 2"*)      panel_menu 1 ;;
    *"Panel 3"*)      panel_menu 2 ;;
    *"Panel 4"*)      panel_menu 3 ;;
    *"Weather City"*) weather_city_menu ;;
    *"Apply"*)        apply_and_reload ;;
    *"Discard"*)      discard_and_quit ;;
  esac
done
