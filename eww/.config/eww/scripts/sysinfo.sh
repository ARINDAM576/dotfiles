#!/usr/bin/env bash
# System monitor helper for eww

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -r "${SCRIPT_DIR}/sensors.conf" ] && source "${SCRIPT_DIR}/sensors.conf"

CPU_FREQ_GLOB="${CPU_FREQ_GLOB:-/sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq}"
CPU_POWER_PATH="${CPU_POWER_PATH:-/sys/class/powercap/intel-rapl:0/energy_uj}"
CPU_TEMP_HWMON="${CPU_TEMP_HWMON:-coretemp}"
GPU_PREFER="${GPU_PREFER:-auto}"
NVIDIA_GPU_INDEX="${NVIDIA_GPU_INDEX:-0}"
DISK_MOUNT="${DISK_MOUNT:-/}"
DISK_MAX_KBPS="${DISK_MAX_KBPS:-51200}"

case "$1" in
  cpu)
    # Read /proc/stat twice over 0.5s for accurate CPU usage
    read -r _ u1 n1 s1 i1 w1 q1 sq1 _ < /proc/stat
    sleep 0.5
    read -r _ u2 n2 s2 i2 w2 q2 sq2 _ < /proc/stat
    idle1=$((i1 + w1))
    idle2=$((i2 + w2))
    total1=$((u1 + n1 + s1 + idle1 + q1 + sq1))
    total2=$((u2 + n2 + s2 + idle2 + q2 + sq2))
    diff_total=$((total2 - total1))
    diff_idle=$((idle2 - idle1))
    if [ "$diff_total" -gt 0 ]; then
      echo $(( (100 * (diff_total - diff_idle)) / diff_total ))
    else
      echo 0
    fi
    ;;
  mem)
    free -m | awk '/^Mem:/ {printf "%.0f", ($3/$2)*100}'
    ;;
  mem_used)
    free -h | awk '/^Mem:/ {print $3}'
    ;;
  mem_total)
    free -h | awk '/^Mem:/ {print $2}'
    ;;
  disk)
    df -h "$DISK_MOUNT" | awk 'NR==2 {gsub(/%/,"",$5); print $5}'
    ;;
  disk_info)
    df -h "$DISK_MOUNT" | awk 'NR==2 {printf "(%s- %s/%s)", $1, $3, $2}'
    ;;
  disk_read|disk_write|disk_read_pct|disk_write_pct)
    if [ -n "$DISK_BLOCK_DEV" ]; then
      dev="$DISK_BLOCK_DEV"
    else
      src=$(findmnt -no SOURCE "$DISK_MOUNT" 2>/dev/null)
      dev=$(lsblk -no PKNAME "$src" 2>/dev/null | head -n1)
      [ -z "$dev" ] && dev=$(basename "$src" 2>/dev/null)
    fi
    if [ -n "$dev" ] && grep -qw "$dev" /proc/diskstats; then
      read -r r1 w1 < <(awk -v d="$dev" '$3==d {print $6, $10}' /proc/diskstats)
      sleep 0.5
      read -r r2 w2 < <(awk -v d="$dev" '$3==d {print $6, $10}' /proc/diskstats)
      rk=$((r2 - r1))
      wk=$((w2 - w1))
      fmt() {
        if [ "$1" -ge 1024 ]; then
          awk -v k="$1" 'BEGIN {printf "%.1fM/s", k/1024}'
        else
          echo "${1}K/s"
        fi
      }
      pct() {
        local p=$(( ($1 * 100) / DISK_MAX_KBPS ))
        [ "$p" -gt 100 ] && p=100
        [ "$1" -gt 0 ] && [ "$p" -lt 4 ] && p=4
        echo "$p"
      }
      case "$1" in
        disk_read)      fmt "$rk" ;;
        disk_write)     fmt "$wk" ;;
        disk_read_pct)  pct "$rk" ;;
        disk_write_pct) pct "$wk" ;;
      esac
    else
      case "$1" in
        disk_read|disk_write) echo "0K/s" ;;
        *) echo 0 ;;
      esac
    fi
    ;;
  temp|cpu_temp)
    if [ -n "$CPU_TEMP_PATH" ] && [ -r "$CPU_TEMP_PATH" ]; then
      echo $(( $(cat "$CPU_TEMP_PATH") / 1000 ))
      exit 0
    fi
    for d in /sys/class/hwmon/hwmon*; do
      if [ "$(cat "$d/name" 2>/dev/null)" = "$CPU_TEMP_HWMON" ] && [ -r "$d/temp1_input" ]; then
        echo $(( $(cat "$d/temp1_input") / 1000 ))
        exit 0
      fi
    done
    for zone in /sys/class/thermal/thermal_zone*/temp; do
      if [ -r "$zone" ]; then
        val=$(cat "$zone" 2>/dev/null)
        if [ -n "$val" ] && [ "$val" -gt 0 ]; then
          echo $((val / 1000))
          exit 0
        fi
      fi
    done
    echo 0
    ;;
  sys_temp)
    if [ -n "$SYS_TEMP_PATH" ] && [ -r "$SYS_TEMP_PATH" ]; then
      echo $(( $(cat "$SYS_TEMP_PATH") / 1000 ))
      exit 0
    fi
    for d in /sys/class/hwmon/hwmon*; do
      name=$(cat "$d/name" 2>/dev/null)
      if [ "$name" != "$CPU_TEMP_HWMON" ] && [ "$name" != "acpitz" ] && [ -r "$d/temp1_input" ]; then
        echo $(( $(cat "$d/temp1_input") / 1000 ))
        exit 0
      fi
    done
    echo 0
    ;;
  fan_rpm)
    if [ -n "$FAN_RPM_PATH" ] && [ -r "$FAN_RPM_PATH" ]; then
      cat "$FAN_RPM_PATH" 2>/dev/null || echo 0
      exit 0
    fi
    for f in /sys/class/hwmon/hwmon*/fan*_input; do
      if [ -r "$f" ]; then
        val=$(cat "$f" 2>/dev/null)
        if [ -n "$val" ] && [ "$val" -gt 0 ]; then
          echo "$val"
          exit 0
        fi
      fi
    done
    echo 0
    ;;
  gpu)
    if command -v nvidia-smi >/dev/null 2>&1; then
      nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1
      exit 0
    fi
    for g in /sys/class/drm/card*/device/gpu_busy_percent; do
      if [ -r "$g" ]; then
        cat "$g"
        exit 0
      fi
    done
    for act in /sys/class/drm/card*/gt_act_freq_mhz; do
      dir=$(dirname "$act")
      if [ -r "$act" ] && [ -r "$dir/gt_max_freq_mhz" ]; then
        a=$(cat "$act")
        m=$(cat "$dir/gt_max_freq_mhz")
        if [ "$m" -gt 0 ]; then
          echo $(( (a * 100) / m ))
          exit 0
        fi
      fi
    done
    echo 0
    ;;
  cpu_tip)
    freq=$(awk '{sum+=$1; n++} END {if(n>0) printf "%.2f GHz", (sum/n)/1000000; else print "N/A"}' $CPU_FREQ_GLOB 2>/dev/null)
    pwr="N/A"
    if [ -r "$CPU_POWER_PATH" ]; then
      e1=$(cat "$CPU_POWER_PATH" 2>/dev/null)
      sleep 0.2
      e2=$(cat "$CPU_POWER_PATH" 2>/dev/null)
      if [ -n "$e1" ] && [ -n "$e2" ] && [ "$e2" -ge "$e1" ]; then
        pwr=$(awk -v a="$e1" -v b="$e2" 'BEGIN {printf "%.1fW", (b-a)/200000}')
      fi
    fi
    ctemp=$($0 cpu_temp)
    echo "Freq: ${freq} | Power: ${pwr} | Temp: ${ctemp}°C"
    ;;
  gpu_tip)
    # 1. Dedicated NVIDIA GPU (when GPU_PREFER is dedicated, or auto & active)
    if [ "$GPU_PREFER" != "integrated" ] && command -v nvidia-smi >/dev/null 2>&1; then
      nv=$(nvidia-smi -i "$NVIDIA_GPU_INDEX" --query-gpu=name,clocks.current.graphics,power.draw,temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1)
      if [ -n "$nv" ]; then
        IFS=',' read -r gname gclk gpwr gtemp gutil <<< "$nv"
        if [ "$GPU_PREFER" = "dedicated" ] || [ "${gutil// /}" -gt 0 ] 2>/dev/null; then
          echo "dGPU: ${gname## } | ${gclk// /} MHz | ${gpwr// /}W | ${gtemp// /}°C"
          exit 0
        fi
      fi
    fi
    # 2. AMD GPU (amdgpu sysfs)
    amd_card="$AMD_DRM_CARD"
    if [ -z "$amd_card" ]; then
      for g in /sys/class/drm/card*/device/gpu_busy_percent; do
        [ -r "$g" ] && amd_card="${g%/device/gpu_busy_percent}" && break
      done
    fi
    if [ "$GPU_PREFER" != "integrated" ] && [ -n "$amd_card" ] && [ -r "$amd_card/device/gpu_busy_percent" ]; then
      gutil=$(cat "$amd_card/device/gpu_busy_percent" 2>/dev/null || echo 0)
      if [ "$GPU_PREFER" = "dedicated" ] || [ "${gutil:-0}" -gt 0 ] 2>/dev/null; then
        gname=$(lspci 2>/dev/null | awk -F': ' '/VGA|3D|Display/ && /AMD|ATI|Radeon/ {print $2; exit}' | sed 's/ (rev .*//')
        gclk=$(awk '/\*/ {gsub(/Mhz/,"",$2); print $2 " MHz"; exit}' "$amd_card/device/pp_dpm_sclk" 2>/dev/null)
        [ -z "$gclk" ] && for f in "$amd_card"/device/hwmon/hwmon*/freq1_input; do [ -r "$f" ] && gclk="$(( $(cat "$f") / 1000000 )) MHz" && break; done
        gpwr="N/A"
        for p in "$amd_card"/device/hwmon/hwmon*/power1_average "$amd_card"/device/hwmon/hwmon*/power1_input; do
          [ -r "$p" ] && gpwr=$(awk -v u="$(cat "$p")" 'BEGIN {printf "%.1fW", u/1000000}') && break
        done
        gtemp="N/A"
        for t in "$amd_card"/device/hwmon/hwmon*/temp1_input; do
          [ -r "$t" ] && gtemp="$(( $(cat "$t") / 1000 ))°C" && break
        done
        echo "AMD: ${gname:-Radeon} | ${gclk:-N/A} | ${gpwr} | ${gtemp}"
        exit 0
      fi
    fi
    # 3. Integrated Intel GPU fallback
    gname=$(lspci 2>/dev/null | awk -F': ' '/VGA|3D|Display/ && /Intel/ {print $2; exit}' | sed 's/ (rev .*//; s/Corporation //')
    [ -z "$gname" ] && gname=$(lspci 2>/dev/null | awk -F': ' '/VGA|3D|Display/ {print $2; exit}' | sed 's/ (rev .*//')
    gfreq="N/A"
    if [ -n "$INTEL_DRM_CARD" ] && [ -r "$INTEL_DRM_CARD/gt_act_freq_mhz" ]; then
      gfreq="$(cat "$INTEL_DRM_CARD/gt_act_freq_mhz") MHz"
    else
      for f in /sys/class/drm/card*/gt_act_freq_mhz; do
        [ -r "$f" ] && gfreq="$(cat "$f") MHz" && break
      done
    fi
    gpwr="N/A"
    for p in /sys/class/powercap/intel-rapl:0:1/energy_uj /sys/class/powercap/intel-rapl:0/intel-rapl:0:1/energy_uj; do
      if [ -r "$p" ]; then
        e1=$(cat "$p" 2>/dev/null); sleep 0.15; e2=$(cat "$p" 2>/dev/null)
        [ -n "$e1" ] && [ -n "$e2" ] && [ "$e2" -ge "$e1" ] && gpwr=$(awk -v a="$e1" -v b="$e2" 'BEGIN {printf "%.1fW", (b-a)/150000}') && break
      fi
    done
    gtemp="$($0 cpu_temp)°C"
    echo "iGPU: ${gname:-Unknown} | ${gfreq} | Power: ${gpwr} | ${gtemp}"
    ;;
  ram_tip)
    cache="/tmp/eww_ram_tip"
    if [ ! -s "$cache" ] || [ $(( $(date +%s) - $(stat -c %Y "$cache" 2>/dev/null || echo 0) )) -gt 3600 ]; then
      speeds=$(inxi -m -c0 2>/dev/null | grep -oE 'speed: [0-9]+ MT/s' | awk '{print $2 " " $3}')
      count=$(echo "$speeds" | grep -c .)
      if [ "$count" -ge 2 ]; then
        joined=$(echo "$speeds" | paste -sd ' / ' -)
        echo "Dual Channel · ${joined}" > "$cache"
      elif [ "$count" -eq 1 ]; then
        echo "Single Channel · ${speeds}" > "$cache"
      else
        echo "RAM Info N/A" > "$cache"
      fi
    fi
    cat "$cache"
    ;;
  temps_json)
    ct=$($0 cpu_temp)
    st=$($0 sys_temp)
    printf '{"cpu_temp":%s,"sys_temp":%s}\n' "${ct:-0}" "${st:-0}"
    ;;
  json)
    STATE="/tmp/eww_sys_prev"
    now_ns=$(date +%s%N)

    # Previous counters
    prev_ns=0; prev_cpu_tot=0; prev_cpu_idle=0; prev_r=0; prev_w=0; prev_ce=0; prev_ge=0
    [ -r "$STATE" ] && source "$STATE"

    dt_ms=$(( (now_ns - prev_ns) / 1000000 ))
    [ "$dt_ms" -le 0 ] && dt_ms=3000

    # CPU %
    read -r _ u n s i w q sq _ < /proc/stat
    cpu_idle=$((i + w))
    cpu_tot=$((u + n + s + cpu_idle + q + sq))
    cpu_pct=0
    if [ "$prev_cpu_tot" -gt 0 ] && [ "$cpu_tot" -gt "$prev_cpu_tot" ]; then
      dt=$((cpu_tot - prev_cpu_tot))
      di=$((cpu_idle - prev_cpu_idle))
      cpu_pct=$(( (100 * (dt - di)) / dt ))
    fi

    # RAM
    read -r mem_pct mem_used <<< "$(free -m | awk '/^Mem:/ {printf "%.0f %.1fG", ($3/$2)*100, $3/1024}')"

    # Disk I/O (zero-sleep delta, cached root block device)
    if [ -n "$DISK_BLOCK_DEV" ]; then
      dev="$DISK_BLOCK_DEV"
    elif [ -s /tmp/eww_static_disk_dev ]; then
      dev=$(cat /tmp/eww_static_disk_dev 2>/dev/null)
    else
      src=$(findmnt -no SOURCE "$DISK_MOUNT" 2>/dev/null)
      dev=$(lsblk -no PKNAME "$src" 2>/dev/null | head -n1)
      [ -z "$dev" ] && dev=$(basename "$src" 2>/dev/null)
      [ -n "$dev" ] && echo "$dev" > /tmp/eww_static_disk_dev
    fi
    cur_r=0; cur_w=0; rk=0; wk=0
    if [ -n "$dev" ] && grep -qw "$dev" /proc/diskstats; then
      read -r cur_r cur_w < <(awk -v d="$dev" '$3==d {print $6, $10}' /proc/diskstats)
      if [ "$prev_r" -gt 0 ] && [ "$cur_r" -ge "$prev_r" ]; then
        # 512B sectors -> KB/s = (sectors * 512 / 1024) / (dt_ms / 1000) = sectors * 500 / dt_ms
        rk=$(( ((cur_r - prev_r) * 500) / dt_ms ))
        wk=$(( ((cur_w - prev_w) * 500) / dt_ms ))
      fi
    fi
    fmt_io() {
      if [ "$1" -ge 1024 ]; then awk -v k="$1" 'BEGIN {printf "%.1fM/s", k/1024}'; else echo "${1}K/s"; fi
    }
    pct_io() {
      local p=$(( ($1 * 100) / DISK_MAX_KBPS ))
      [ "$p" -gt 100 ] && p=100
      [ "$1" -gt 0 ] && [ "$p" -lt 4 ] && p=4
      echo "$p"
    }

    # CPU Power (zero-sleep delta)
    cur_ce=0; cpu_pwr="N/A"
    if [ -r "$CPU_POWER_PATH" ]; then
      cur_ce=$(cat "$CPU_POWER_PATH" 2>/dev/null || echo 0)
      if [ "$prev_ce" -gt 0 ] && [ "$cur_ce" -ge "$prev_ce" ]; then
        cpu_pwr=$(awk -v d="$((cur_ce - prev_ce))" -v ms="$dt_ms" 'BEGIN {printf "%.1fW", (d/1000000)/(ms/1000)}')
      fi
    fi

    # iGPU Power (zero-sleep delta)
    cur_ge=0; igpu_pwr="N/A"
    for p in /sys/class/powercap/intel-rapl:0:1/energy_uj /sys/class/powercap/intel-rapl:0/intel-rapl:0:1/energy_uj; do
      if [ -r "$p" ]; then
        cur_ge=$(cat "$p" 2>/dev/null || echo 0)
        if [ "$prev_ge" -gt 0 ] && [ "$cur_ge" -ge "$prev_ge" ]; then
          igpu_pwr=$(awk -v d="$((cur_ge - prev_ge))" -v ms="$dt_ms" 'BEGIN {printf "%.1fW", (d/1000000)/(ms/1000)}')
        fi
        break
      fi
    done

    cat > "$STATE" <<EOF
prev_ns=$now_ns
prev_cpu_tot=$cpu_tot
prev_cpu_idle=$cpu_idle
prev_r=$cur_r
prev_w=$cur_w
prev_ce=$cur_ce
prev_ge=$cur_ge
EOF

    ctemp=$($0 cpu_temp)
    stemp=$($0 sys_temp)
    fan=$($0 fan_rpm)
    gpu_pct=$($0 gpu)

    # Fan animation class based on fan RPM, power profile, and AC/battery state
    fan_cls="fan-stopped"
    if [ "${fan:-0}" -gt 0 ]; then
      prof=$(powerprofilesctl get 2>/dev/null || echo "balanced")
      on_bat=0
      bat_pct=100
      for b in /sys/class/power_supply/BAT*; do
        if [ -r "$b/status" ] && [ -r "$b/capacity" ]; then
          bat_pct=$(cat "$b/capacity" 2>/dev/null || echo 100)
          [ "$(cat "$b/status" 2>/dev/null)" = "Discharging" ] && on_bat=1
          break
        fi
      done

      periodic_cls="fan-stopped"
      [ $(( ($(date +%s) / 3) % 5 )) -eq 0 ] && periodic_cls="fan-smooth"

      if [ "$on_bat" -eq 1 ]; then
        if [ "$bat_pct" -lt 30 ] || [ "$prof" = "power-saver" ]; then
          fan_cls="fan-stopped"
        elif [ "$prof" = "balanced" ]; then
          fan_cls="$periodic_cls"
        else
          fan_cls="fan-smooth"
        fi
      else
        if [ "$prof" = "power-saver" ]; then
          fan_cls="$periodic_cls"
        elif [ "$prof" = "balanced" ]; then
          fan_cls="fan-smooth"
        else
          if [ "$fan" -ge 2000 ]; then
            fan_cls="fan-perf-fast"
          elif [ "$fan" -ge 1200 ]; then
            fan_cls="fan-perf-med"
          else
            fan_cls="fan-perf-low"
          fi
        fi
      fi
    fi
    cfreq=$(awk '{sum+=$1; n++} END {if(n>0) printf "%.2f GHz", (sum/n)/1000000; else print "N/A"}' $CPU_FREQ_GLOB 2>/dev/null)
    cpu_tip="Freq: ${cfreq} | Power: ${cpu_pwr} | Temp: ${ctemp}°C"

    # GPU tooltip (uses zero-sleep igpu_pwr when Intel)
    gpu_tip=""
    if [ "$GPU_PREFER" != "integrated" ] && command -v nvidia-smi >/dev/null 2>&1; then
      nv=$(nvidia-smi -i "$NVIDIA_GPU_INDEX" --query-gpu=name,clocks.current.graphics,power.draw,temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1)
      if [ -n "$nv" ]; then
        IFS=',' read -r gname gclk gpwr gtemp gutil <<< "$nv"
        if [ "$GPU_PREFER" = "dedicated" ] || [ "${gutil// /}" -gt 0 ] 2>/dev/null; then
          gpu_tip="dGPU: ${gname## } | ${gclk// /} MHz | ${gpwr// /}W | ${gtemp// /}°C"
        fi
      fi
    fi
    if [ -z "$gpu_tip" ]; then
      if [ -s /tmp/eww_static_igpu_name ]; then
        gname=$(cat /tmp/eww_static_igpu_name 2>/dev/null)
      else
        gname=$(lspci 2>/dev/null | awk -F': ' '/VGA|3D|Display/ && /Intel/ {print $2; exit}' | sed 's/ (rev .*//; s/Corporation //')
        [ -n "$gname" ] && echo "$gname" > /tmp/eww_static_igpu_name
      fi
      gfreq="N/A"
      for f in /sys/class/drm/card*/gt_act_freq_mhz; do [ -r "$f" ] && gfreq="$(cat "$f") MHz" && break; done
      gpu_tip="iGPU: ${gname:-Unknown} | ${gfreq} | Power: ${igpu_pwr} | ${ctemp}°C"
    fi

    jq -nc \
      --argjson cpu "$cpu_pct" \
      --argjson gpu "${gpu_pct:-0}" \
      --argjson mem "${mem_pct:-0}" \
      --arg mem_used "${mem_used:-0G}" \
      --arg dr "$(fmt_io "$rk")" \
      --arg dw "$(fmt_io "$wk")" \
      --argjson drp "$(pct_io "$rk")" \
      --argjson dwp "$(pct_io "$wk")" \
      --argjson ctemp "${ctemp:-0}" \
      --argjson stemp "${stemp:-0}" \
      --argjson fan "${fan:-0}" \
      --arg fan_cls "$fan_cls" \
      --arg ctip "$cpu_tip" \
      --arg gtip "$gpu_tip" \
      '{cpu:$cpu, gpu:$gpu, mem:$mem, mem_used:$mem_used, dr:$dr, dw:$dw, drp:$drp, dwp:$dwp, ctemp:$ctemp, stemp:$stemp, fan:$fan, fan_cls:$fan_cls, ctip:$ctip, gtip:$gtip}'
    ;;
  *)
    echo "Usage: $0 {cpu|mem|mem_used|mem_total|disk|temp|cpu_temp|sys_temp|fan_rpm|gpu|cpu_tip|gpu_tip|ram_tip|json|temps_json}"
    exit 1
    ;;
esac
