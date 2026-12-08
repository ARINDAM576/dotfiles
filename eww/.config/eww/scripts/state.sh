#!/usr/bin/env bash
# Persist widget collapsed/expanded & clock/calendar layout states

STATE_FILE="$HOME/.config/eww/widget_state.json"
EWW_CFG="$HOME/.config/eww"

init_file() {
  if [ ! -s "$STATE_FILE" ]; then
    cat > "$STATE_FILE" << 'EOF'
{
  "show_clock": true,
  "show_sysmon": true,
  "show_cal": false,
  "show_music": true,
  "show_weather": true,
  "show_notes": true,
  "clock_pos": 0,
  "cal_above": false
}
EOF
  fi
}

init_file

case "$1" in
  toggle)
    var="$2"
    [ -z "$var" ] && exit 1
    new_val=$(python3 - "$STATE_FILE" "$var" << 'EOF'
import json, sys
p, k = sys.argv[1], sys.argv[2]
d = json.load(open(p))
d[k] = not bool(d.get(k, True))
json.dump(d, open(p, "w"), indent=2)
print("true" if d[k] else "false")
EOF
)
    eww -c "$EWW_CFG" update "${var}=${new_val}" >/dev/null 2>&1
    ;;
  set)
    var="$2"
    val="$3"
    [ -z "$var" ] && exit 1
    python3 - "$STATE_FILE" "$var" "$val" << 'EOF'
import json, sys
p, k, v = sys.argv[1], sys.argv[2], sys.argv[3]
d = json.load(open(p))
if v == "true":
    d[k] = True
elif v == "false":
    d[k] = False
elif v.isdigit():
    d[k] = int(v)
else:
    d[k] = v
json.dump(d, open(p, "w"), indent=2)
EOF
    ;;
  restore)
    args=$(python3 - "$STATE_FILE" << 'EOF'
import json, sys
d = json.load(open(sys.argv[1]))
out = []
for k, v in d.items():
    if isinstance(v, bool):
        out.append(f"{k}={'true' if v else 'false'}")
    else:
        out.append(f"{k}={v}")
print(" ".join(out))
EOF
)
    [ -n "$args" ] && timeout -s KILL 3 eww -c "$EWW_CFG" update $args >/dev/null 2>&1
    timeout -s KILL 3 eww -c "$EWW_CFG" update notes_text="$("$EWW_CFG/scripts/notes.sh" read)" >/dev/null 2>&1
    ;;
  *)
    echo "Usage: $0 {toggle <var>|set <var> <val>|restore}"
    exit 1
    ;;
esac
