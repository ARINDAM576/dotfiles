#!/usr/bin/env bash
# Notes widget helper for eww
NOTES_FILE="$HOME/.config/eww/notes.txt"
EWW_CFG="$HOME/.config/eww"
touch "$NOTES_FILE"

case "$1" in
  read)
    if [ -s "$NOTES_FILE" ]; then
      cat "$NOTES_FILE"
    else
      echo "Click to write a note..."
    fi
    ;;
  edit)
    eww -c "$EWW_CFG" update notes_editing=true >/dev/null 2>&1
    out=$(yad --text-info --editable --wrap \
      --title="eww-notes-editor" \
      --width=260 --height=200 \
      --filename="$NOTES_FILE" \
      --button="Save (Ctrl+Enter):0" --button="Cancel:1" 2>/dev/null)
    rc=$?
    if [ "$rc" -eq 0 ]; then
      printf '%s' "$out" > "$NOTES_FILE"
    fi
    eww -c "$EWW_CFG" update notes_editing=false notes_text="$($0 read)" >/dev/null 2>&1
    ;;
  clear)
    : > "$NOTES_FILE"
    eww -c "$EWW_CFG" update notes_text="$($0 read)" >/dev/null 2>&1
    ;;
  *)
    echo "Usage: $0 {read|edit|clear}"
    exit 1
    ;;
esac
