#!/usr/bin/env bash
# Weather helper for eww using wttr.in (auto-detects location by IP, or set CITY)
# Usage: weather.sh {temp|desc|icon|city|humidity|wind}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -r "${SCRIPT_DIR}/sensors.conf" ] && source "${SCRIPT_DIR}/sensors.conf"

CITY="${EWW_WEATHER_CITY:-}"
CACHE_FILE="/tmp/eww_weather_cache.json"
CACHE_TTL="${WEATHER_CACHE_TTL:-900}" # 15 minutes

fetch_weather() {
  local now mtime age
  now=$(date +%s)
  if [ -f "$CACHE_FILE" ]; then
    mtime=$(stat -c %Y "$CACHE_FILE" 2>/dev/null || echo 0)
    age=$((now - mtime))
    if [ "$age" -lt "$CACHE_TTL" ] && [ -s "$CACHE_FILE" ]; then
      return 0
    fi
  fi

  local url="https://wttr.in/${CITY}?format=j1"
  curl -sf --max-time 5 "$url" -o "${CACHE_FILE}.tmp" && mv "${CACHE_FILE}.tmp" "$CACHE_FILE"
}

fetch_weather

if [ ! -s "$CACHE_FILE" ]; then
  case "$1" in
    temp) echo "--°C" ;;
    desc) echo "Offline" ;;
    icon) echo "󰖐" ;;
    city) echo "Unknown" ;;
    humidity) echo "--%" ;;
    wind) echo "-- km/h" ;;
  esac
  exit 0
fi

case "$1" in
  temp)
    jq -r '.current_condition[0].temp_C + "°C"' "$CACHE_FILE" 2>/dev/null || echo "--°C"
    ;;
  desc)
    jq -r '.current_condition[0].weatherDesc[0].value' "$CACHE_FILE" 2>/dev/null || echo "Unknown"
    ;;
  city)
    jq -r '.nearest_area[0].areaName[0].value' "$CACHE_FILE" 2>/dev/null || echo "Local"
    ;;
  humidity)
    jq -r '.current_condition[0].humidity + "%"' "$CACHE_FILE" 2>/dev/null || echo "--%"
    ;;
  wind)
    jq -r '.current_condition[0].windspeedKmph + " km/h"' "$CACHE_FILE" 2>/dev/null || echo "-- km/h"
    ;;
  icon)
    code=$(jq -r '.current_condition[0].weatherCode' "$CACHE_FILE" 2>/dev/null)
    case "$code" in
      113) echo "󰖙" ;; # Sunny / Clear
      116) echo "󰖕" ;; # Partly cloudy
      119|122) echo "󰖐" ;; # Cloudy / Overcast
      143|248|260) echo "󰖑" ;; # Fog / Mist
      176|263|266|293|296|299|302|305|308|353|356|359) echo "󰖗" ;; # Rain
      179|182|185|227|230|323|326|329|332|335|338|368|371) echo "󰖘" ;; # Snow
      200|386|389|392|395) echo "󰖓" ;; # Thunder
      *) echo "󰖐" ;;
    esac
    ;;
  json)
    temp=$(jq -r '.current_condition[0].temp_C + "°C"' "$CACHE_FILE" 2>/dev/null || echo "--°C")
    desc=$(jq -r '.current_condition[0].weatherDesc[0].value' "$CACHE_FILE" 2>/dev/null || echo "Unknown")
    city=$(jq -r '.nearest_area[0].areaName[0].value' "$CACHE_FILE" 2>/dev/null || echo "Local")
    hum=$(jq -r '.current_condition[0].humidity + "%"' "$CACHE_FILE" 2>/dev/null || echo "--%")
    wind=$(jq -r '.current_condition[0].windspeedKmph + " km/h"' "$CACHE_FILE" 2>/dev/null || echo "-- km/h")
    icon=$($0 icon)
    code=$(jq -r '.current_condition[0].weatherCode' "$CACHE_FILE" 2>/dev/null)
    case "$code" in
      113) rgb="249,226,175" ;; # Sunny / Clear (Yellow)
      116) rgb="250,179,135" ;; # Partly cloudy (Peach)
      119|122) rgb="180,190,254" ;; # Cloudy / Overcast (Lavender)
      143|248|260) rgb="148,226,213" ;; # Fog / Mist (Teal)
      176|263|266|293|296|299|302|305|308|353|356|359) rgb="116,199,236" ;; # Rain (Sapphire)
      179|182|185|227|230|323|326|329|332|335|338|368|371) rgb="205,214,244" ;; # Snow (Text)
      200|386|389|392|395) rgb="203,166,247" ;; # Thunder (Mauve)
      *) rgb="203,166,247" ;;
    esac
    jq -nc --arg temp "$temp" --arg desc "$desc" --arg city "$city" --arg hum "$hum" --arg wind "$wind" --arg icon "$icon" \
      --arg glow "rgba(${rgb},0.45)" --arg border "rgba(${rgb},0.75)" \
      '{temp:$temp, desc:$desc, city:$city, hum:$hum, wind:$wind, icon:$icon, glow:$glow, border:$border}'
    ;;
  *)
    echo "Usage: $0 {temp|desc|icon|city|humidity|wind|json}"
    exit 1
    ;;
esac
