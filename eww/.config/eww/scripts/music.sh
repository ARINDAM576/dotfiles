#!/usr/bin/env bash
# Music player helper for eww using playerctl

COVER_DIR="/tmp/eww_cd_cache"
COVER_STOP_GIF_PATH="/tmp/eww_music_cd_stop.gif"
MARQUEE_STATE="/tmp/eww_music_marquee"
MARQUEE_SRC="/tmp/eww_music_marquee_src"
PLAYER_IDX_FILE="/tmp/eww_music_player_idx"
EWW_CFG="$HOME/.config/eww"
mkdir -p "$COVER_DIR"

get_players() {
  playerctl -l 2>/dev/null | grep -v '^kdeconnect'
}

get_active_player() {
  local -a plist
  mapfile -t plist < <(get_players)
  local count=${#plist[@]}
  if [ "$count" -eq 0 ]; then
    echo ""
    return
  fi
  local idx=0
  [ -r "$PLAYER_IDX_FILE" ] && idx=$(cat "$PLAYER_IDX_FILE" 2>/dev/null || echo 0)
  idx=$(( idx % count ))
  [ "$idx" -lt 0 ] && idx=$(( idx + count ))
  echo "${plist[$idx]}"
}

pctl() {
  local p
  p=$(get_active_player)
  if [ -n "$p" ]; then
    playerctl -p "$p" "$@"
  else
    playerctl "$@"
  fi
}

get_status() {
  pctl status 2>/dev/null || echo "Stopped"
}

get_title_raw() {
  local title
  title=$(pctl metadata title 2>/dev/null)
  echo "${title:-Nothing Playing}"
}

get_artist_raw() {
  local artist
  artist=$(pctl metadata artist 2>/dev/null)
  echo "${artist:-Unknown Artist}"
}

get_album_raw() {
  pctl metadata album 2>/dev/null
}

get_cover_bundle() {
  local url track_url yt_id key cdir c_png c_gif c_stop c_glow
  url=$(pctl metadata mpris:artUrl 2>/dev/null)
  track_url=$(pctl metadata xesam:url 2>/dev/null)
  if [[ "$track_url" =~ youtube\.com/watch\?v=([^&]+) ]] || [[ "$track_url" =~ youtu\.be/([^?&]+) ]]; then
    yt_id="${BASH_REMATCH[1]}"
    url="yt:${yt_id}"
  fi
  if [ -z "$url" ]; then
    echo "|||203,166,247"
    return
  fi

  key=$(printf '%s' "$url" | md5sum | awk '{print $1}')
  cdir="${COVER_DIR}/${key}"
  c_png="${cdir}/cover.png"
  c_gif="${cdir}/cd.gif"
  c_rew="${cdir}/rewind.gif"
  c_glow="${cdir}/glow.txt"

  if [ -s "$c_png" ] && [ -s "$c_gif" ] && [ -s "$c_rew" ] && [ -s "$c_glow" ]; then
    echo "${c_png}|${c_gif}|${c_rew}|$(cat "$c_glow")"
    return
  fi

  mkdir -p "$cdir"
  local tmp="${cdir}/raw"
  if [[ "$url" == yt:* ]]; then
    yt_id="${url#yt:}"
    curl -sfL --max-time 3 "https://i.ytimg.com/vi/${yt_id}/maxresdefault.jpg" -o "$tmp" 2>/dev/null \
      || curl -sfL --max-time 3 "https://i.ytimg.com/vi/${yt_id}/hqdefault.jpg" -o "$tmp" 2>/dev/null \
      || { echo "|||203,166,247"; return; }
  elif [[ "$url" == file://* ]]; then
    cp "${url#file://}" "$tmp" 2>/dev/null || { echo "|||203,166,247"; return; }
  elif [[ "$url" == http* ]]; then
    curl -sL --max-time 3 "$url" -o "$tmp" 2>/dev/null || { echo "|||203,166,247"; return; }
  else
    echo "|||203,166,247"
    return
  fi

  python3 - "$tmp" "$c_png" "$c_gif" "$c_rew" "$c_glow" << 'EOF'
import colorsys, shutil, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFilter

src, out_png, out_gif, out_rew, out_glow = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
OUT_SIZE = 92
CD_SIZE = 82
SS = OUT_SIZE * 4  # 4x supersampling for ultra-smooth anti-aliased edges
CD_SS = CD_SIZE * 4
PAD = (SS - CD_SS) // 2

im = Image.open(src).convert("RGBA")

# Extract true dominant color using MedianCut quantization + pixel frequency
small = im.convert("RGB").resize((48, 48), Image.Resampling.BILINEAR)
pixels = list(small.getdata())
gray_cnt = sum(1 for r, g, b in pixels if colorsys.rgb_to_hsv(r/255.0, g/255.0, b/255.0)[1] < 0.20)

if gray_cnt > len(pixels) * 0.75:
    best_rgb = (232, 238, 255)
else:
    q = small.quantize(colors=8, method=Image.Quantize.MEDIANCUT)
    pal = q.getpalette()
    counts = q.getcolors()
    best_hsv = None
    best_weight = -1.0
    for cnt, idx in counts:
        r, g, b = pal[idx*3], pal[idx*3+1], pal[idx*3+2]
        h, s, v = colorsys.rgb_to_hsv(r/255.0, g/255.0, b/255.0)
        if v < 0.14 or s < 0.18:
            continue
        weight = cnt * (0.4 + 0.6 * s)
        if weight > best_weight:
            best_weight = weight
            best_hsv = (h, s, v)
    if best_hsv is None:
        best_rgb = (232, 238, 255)
    else:
        pastel_s = min(max(best_hsv[1], 0.48), 0.68)
        br, bg, bb = colorsys.hsv_to_rgb(best_hsv[0], pastel_s, 1.0)
        best_rgb = (int(br * 255), int(bg * 255), int(bb * 255))

with open(out_glow, "w") as gf:
    gf.write(f"{best_rgb[0]},{best_rgb[1]},{best_rgb[2]}")

w, h = im.size
s = min(w, h)
im = im.crop(((w - s) // 2, (h - s) // 2, (w + s) // 2, (h + s) // 2))
im = im.resize((CD_SS, CD_SS), Image.Resampling.LANCZOS).filter(ImageFilter.UnsharpMask(radius=0.8, percent=80, threshold=2))

mask = Image.new("L", (CD_SS, CD_SS), 0)
d = ImageDraw.Draw(mask)
d.ellipse((2, 2, CD_SS - 3, CD_SS - 3), fill=255)
hole_r = 22
cx = CD_SS // 2
d.ellipse((cx - hole_r, cx - hole_r, cx + hole_r, cx + hole_r), fill=0)

cd = Image.new("RGBA", (CD_SS, CD_SS), (0, 0, 0, 0))
cd.paste(im, (0, 0), mask)
ring = ImageDraw.Draw(cd)
ring_r = 36
ring.ellipse((cx - ring_r, cx - ring_r, cx + ring_r, cx + ring_r), outline=(203, 166, 247, 175), width=6)
ring.ellipse((cx - hole_r, cx - hole_r, cx + hole_r, cx + hole_r), outline=(30, 30, 46, 220), width=4)

# Soft circular drop shadow baked underneath the CD
shadow = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
sd = ImageDraw.Draw(shadow)
sd.ellipse((PAD + 4, PAD + 6, PAD + CD_SS + 4, PAD + CD_SS + 6), fill=(0, 0, 0, 175))
shadow = shadow.filter(ImageFilter.GaussianBlur(radius=10))

def compose_frame(rotated_cd):
    canvas = shadow.copy()
    canvas.paste(rotated_cd, (PAD, PAD), rotated_cd)
    return canvas.resize((OUT_SIZE, OUT_SIZE), Image.Resampling.LANCZOS)

def matte_for_gif(rotated_cd):
    # Pre-blend CD's 4x-SS anti-aliased rim against #1e1e2e without baking outer shadow halo
    rgba_img = rotated_cd.resize((OUT_SIZE, OUT_SIZE), Image.Resampling.LANCZOS)
    bg = Image.new("RGBA", rgba_img.size, (30, 30, 46, 255))
    blended = Image.alpha_composite(bg, rgba_img)
    _, _, _, a = rgba_img.split()
    hard_a = a.point(lambda v: 255 if v >= 128 else 0)
    r, g, b, _ = blended.split()
    return Image.merge("RGBA", (r, g, b, hard_a))

compose_frame(cd).save(out_png)

# 180 frames (2 deg/step) at 50 FPS = 3.6s per spin
tmpdir = tempfile.mkdtemp(prefix="eww_cd_")
try:
    for i in range(180):
        rot = cd.rotate(-i * 2, resample=Image.Resampling.BICUBIC)
        matte_for_gif(rot).save(f"{tmpdir}/f_{i:03d}.png")
    subprocess.run([
        "ffmpeg", "-y", "-framerate", "50", "-i", f"{tmpdir}/f_%03d.png",
        "-vf", "split[s0][s1];[s0]palettegen=reserve_transparent=1[p];[s1][p]paletteuse=alpha_threshold=128",
        out_gif
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)

    # 30-frame reverse (counter-clockwise) high-speed ease-out rewind: 0 -> +720 deg (0.60s at 50 FPS)
    rew_dir = tempfile.mkdtemp(prefix="eww_cd_rew_")
    try:
        n_rew = 30
        for j in range(n_rew):
            t = j / (n_rew - 1)
            eased = 1.0 - (1.0 - t) ** 3
            ang = 720.0 * eased
            rot = cd.rotate(ang, resample=Image.Resampling.BICUBIC)
            matte_for_gif(rot).save(f"{rew_dir}/r_{j:02d}.png")
        subprocess.run([
            "ffmpeg", "-y", "-framerate", "50", "-i", f"{rew_dir}/r_%02d.png",
            "-vf", "split[s0][s1];[s0]palettegen=reserve_transparent=1[p];[s1][p]paletteuse=alpha_threshold=128",
            "-loop", "-1", out_rew
        ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    finally:
        shutil.rmtree(rew_dir, ignore_errors=True)
finally:
    shutil.rmtree(tmpdir, ignore_errors=True)
EOF
  if [ -s "$c_png" ]; then
    echo "${c_png}|${c_gif}|${c_rew}|$(cat "$c_glow" 2>/dev/null || echo '203,166,247')"
  else
    echo "|||203,166,247"
  fi
}

get_percent() {
  local pos len
  pos=$(pctl position 2>/dev/null)
  len=$(pctl metadata mpris:length 2>/dev/null)
  if [ -n "$pos" ] && [ -n "$len" ] && [ "$len" -gt 0 ]; then
    awk -v p="$pos" -v l="$len" 'BEGIN {printf "%.0f", (p / (l / 1000000)) * 100}'
  else
    echo 0
  fi
}

get_duration_and_left() {
  local pos len
  pos=$(pctl position 2>/dev/null)
  len=$(pctl metadata mpris:length 2>/dev/null)
  if [ -n "$pos" ] && [ -n "$len" ] && [ "$len" -gt 0 ]; then
    awk -v p="$pos" -v l="$len" 'BEGIN {
      ps = int(p); ls = int(l / 1000000); rem = ls - ps; if (rem < 0) rem = 0;
      printf "%d:%02d / %d:%02d|-%d:%02d", int(ps/60), ps%60, int(ls/60), ls%60, int(rem/60), rem%60
    }'
  else
    echo "0:00 / 0:00|-0:00"
  fi
}

seek_percent() {
  local pct="$1" len target
  len=$(pctl metadata mpris:length 2>/dev/null)
  if [ -n "$len" ] && [ "$len" -gt 0 ]; then
    target=$(awk -v p="$pct" -v l="$len" 'BEGIN {printf "%.1f", (p / 100) * (l / 1000000)}')
    pctl position "$target" 2>/dev/null
    eww -c "$EWW_CFG" update music_progress="$("$0" progress)" >/dev/null 2>&1 &
  fi
}

get_progress_json() {
  local pos_len
  pos_len=$(pctl metadata --format '{{position}}|{{mpris:length}}' 2>/dev/null)
  if [ -n "$pos_len" ]; then
    printf '%s\n' "$pos_len" | awk -F'|' '{
      if ($2 <= 0) { print "{\"duration\":\"0:00 / 0:00\",\"time_left\":\"-0:00\",\"percent\":0}"; exit }
      ps = int($1 / 1000000); ls = int($2 / 1000000);
      rem = ls - ps; if (rem < 0) rem = 0;
      pct = int((($1 / $2) * 100) + 0.5);
      if (pct < 0) pct = 0; if (pct > 100) pct = 100;
      printf "{\"duration\":\"%d:%02d / %d:%02d\",\"time_left\":\"-%d:%02d\",\"percent\":%d}\n", int(ps/60), ps%60, int(ls/60), ls%60, int(rem/60), rem%60, pct
    }'
  else
    echo '{"duration":"0:00 / 0:00","time_left":"-0:00","percent":0}'
  fi
}

scroll_player() {
  local dir="$1"
  local -a plist
  mapfile -t plist < <(get_players)
  local count=${#plist[@]}
  [ "$count" -le 1 ] && return 0

  local idx=0
  [ -r "$PLAYER_IDX_FILE" ] && idx=$(cat "$PLAYER_IDX_FILE" 2>/dev/null || echo 0)
  if [ "$dir" = "down" ]; then
    idx=$(( (idx + 1) % count ))
  else
    idx=$(( (idx - 1 + count) % count ))
  fi
  echo "$idx" > "$PLAYER_IDX_FILE"

  eww -c "$EWW_CFG" update music_switching=true >/dev/null 2>&1
  sleep 0.14
  local data prog
  data=$("$0" json)
  prog=$(get_progress_json)
  eww -c "$EWW_CFG" update music_info="$data" music_progress="$prog" music_switching=false >/dev/null 2>&1
}

case "$1" in
  status) get_status ;;
  title) get_title_raw ;;
  artist) get_artist_raw ;;
  cover) get_cover_bundle | cut -d'|' -f1 ;;
  percent) get_percent ;;
  duration) get_duration_and_left | cut -d'|' -f1 ;;
  seek) seek_percent "$2" ;;
  scroll) scroll_player "$2" ;;
  toggle) pctl play-pause 2>/dev/null ;;
  next) pctl next 2>/dev/null ;;
  prev)
    before_t=$(get_title_raw)
    pctl previous 2>/dev/null
    (
      sleep 0.25
      after_t=$(get_title_raw)
      if [ "$after_t" = "$before_t" ] && [ -n "$before_t" ]; then
        eww -c "$EWW_CFG" update music_rewinding=true >/dev/null 2>&1
        sleep 0.60
        eww -c "$EWW_CFG" update music_rewinding=false >/dev/null 2>&1
      fi
    ) &
    ;;
  json)
    mapfile -t plist < <(get_players)
    pcount=${#plist[@]}
    pidx=0
    pbadge=""
    if [ "$pcount" -gt 1 ]; then
      [ -r "$PLAYER_IDX_FILE" ] && pidx=$(cat "$PLAYER_IDX_FILE" 2>/dev/null || echo 0)
      pidx=$(( pidx % pcount ))
      [ "$pidx" -lt 0 ] && pidx=$(( pidx + pcount ))
      pbadge=" ($((pidx + 1))/${pcount})"
    fi

    raw_title=$(get_title_raw)
    raw_artist=$(get_artist_raw)
    raw_album=$(get_album_raw)
    status=$(get_status)
    IFS='|' read -r c_png c_gif c_rew cover_glow <<< "$(get_cover_bundle)"
    [ -z "$cover_glow" ] && cover_glow="203,166,247"
    last_key_file="/tmp/eww_last_cover_png"
    last_title_file="/tmp/eww_last_track_title"
    prev_png=""
    prev_title=""
    [ -r "$last_key_file" ] && prev_png=$(cat "$last_key_file" 2>/dev/null)
    [ -r "$last_title_file" ] && prev_title=$(cat "$last_title_file" 2>/dev/null)

    if [ "$raw_title" != "$prev_title" ] || [ "$c_png" != "$prev_png" ]; then
      echo "$raw_title" > "$last_title_file"
      [ -n "$c_png" ] && echo "$c_png" > "$last_key_file"
      if [ -n "$prev_title" ] && [ -n "$c_png" ]; then
        (
          # 1. Slide right completely into view
          eww -c "$EWW_CFG" update music_cd_phase="slide_out" >/dev/null 2>&1
          sleep 0.45
          # 2. Fade old CD slowly
          eww -c "$EWW_CFG" update music_cd_phase="fade_old" >/dev/null 2>&1
          sleep 0.55
          # 3. Swap to new CD & place quickly on top
          eww -c "$EWW_CFG" update music_c_png="$c_png" music_c_gif="$c_gif" music_c_rew="$c_rew" music_cd_phase="drop_new" >/dev/null 2>&1
          sleep 0.35
          # 4. Slide back to the left
          eww -c "$EWW_CFG" update music_cd_phase="rest" >/dev/null 2>&1
        ) &
      elif [ -n "$c_png" ]; then
        eww -c "$EWW_CFG" update music_c_png="$c_png" music_c_gif="$c_gif" music_c_rew="$c_rew" music_cd_phase="rest" >/dev/null 2>&1 &
      fi
    fi
    percent=$(get_percent)
    IFS='|' read -r duration time_left <<< "$(get_duration_and_left)"

    # Artist + features tooltip
    feat=$(echo "$raw_title" | grep -oiE '\((feat\.|ft\.|with)[^)]+\)' | head -n1 | tr -d '()')
    if [ -n "$feat" ]; then
      artist_tip="${raw_artist} (${feat})"
    else
      artist_tip="${raw_artist}"
    fi

    # Album / Playlist display & tooltip logic
    playlist=$(pctl metadata --format '{{xesam:playlist}}' 2>/dev/null)
    if [ -z "$playlist" ]; then
      track_url=$(pctl metadata xesam:url 2>/dev/null)
      if [[ "$track_url" =~ [\?\&]list=([^&]+) ]]; then
        pl_id="${BASH_REMATCH[1]}"
        pl_cache="/tmp/eww_yt_pl_${pl_id}"
        if [ -s "$pl_cache" ]; then
          playlist=$(cat "$pl_cache" 2>/dev/null)
        else
          playlist=$(curl -sfL --max-time 2 "https://www.youtube.com/oembed?url=https://www.youtube.com/playlist?list=${pl_id}&format=json" 2>/dev/null | jq -r '.title // empty' 2>/dev/null)
          [ -n "$playlist" ] && echo "$playlist" > "$pl_cache"
        fi
      fi
    fi
    album_src=""
    album_tip=""
    album_visible=false

    if [ -n "$raw_album" ]; then
      album_src="$raw_album"
      album_visible=true
      [ -n "$playlist" ] && album_tip="Playlist: ${playlist}"
    fi

    # Check if marquee should be hover-only (paused, on battery, or AC power-saver)
    hover_only=false
    if [ "$status" != "Playing" ]; then
      hover_only=true
    else
      for b in /sys/class/power_supply/BAT*; do
        if [ -r "$b/status" ] && [ "$(cat "$b/status" 2>/dev/null)" = "Discharging" ]; then
          hover_only=true
          break
        fi
      done
      if [ "$hover_only" = false ] && [ "$(powerprofilesctl get 2>/dev/null)" = "power-saver" ]; then
        hover_only=true
      fi
    fi

    marquee_cls() {
      local l=${#1} prefix="marquee-"
      [ "$hover_only" = true ] && prefix="marquee-hover-"
      if [ "$l" -le 22 ]; then echo ""
      elif [ "$l" -le 38 ]; then echo "${prefix}sm"
      elif [ "$l" -le 58 ]; then echo "${prefix}md"
      elif [ "$l" -le 80 ]; then echo "${prefix}lg"
      else echo "${prefix}xl"
      fi
    }
    t_cls=$(marquee_cls "$raw_title")
    a_cls=$(marquee_cls "$album_src")

    active_p=$(get_active_player)
    src_name="${active_p%%.*}"
    src_name="${src_name^}"
    [ -z "$src_name" ] && src_name="Player"
    if [ -n "$playlist" ]; then
      cd_tip="${src_name} - ${playlist}"
    else
      cd_tip="${src_name}"
    fi

    jq -nc \
      --arg status "$status" \
      --arg title "$raw_title" \
      --arg full_title "$raw_title" \
      --arg artist "$raw_artist" \
      --arg artist_tip "$artist_tip" \
      --arg album "$album_src" \
      --arg album_tip "$album_tip" \
      --arg cd_tip "$cd_tip" \
      --argjson album_visible "$album_visible" \
      --arg title_cls "$t_cls" \
      --arg album_cls "$a_cls" \
      --arg c_png "$c_png" \
      --arg c_gif "$c_gif" \
      --arg c_rew "$c_rew" \
      --arg cover_glow "rgba(${cover_glow},0.65)" \
      --arg cover_border "rgba(${cover_glow},0.80)" \
      --arg duration "$duration" \
      --arg time_left "$time_left" \
      --arg pbadge "$pbadge" \
      --argjson percent "$percent" \
      '{status:$status, title:$title, full_title:$full_title, artist:$artist, artist_tip:$artist_tip, album:$album, album_tip:$album_tip, cd_tip:$cd_tip, album_visible:$album_visible, title_cls:$title_cls, album_cls:$album_cls, c_png:$c_png, c_gif:$c_gif, c_rew:$c_rew, cover_glow:$cover_glow, cover_border:$cover_border, duration:$duration, time_left:$time_left, pbadge:$pbadge, percent:$percent}'
    ;;
  marquee)
    raw_title=""
    album_src=""
    if [ -r "$MARQUEE_SRC" ]; then
      { IFS= read -r raw_title; IFS= read -r album_src; } < "$MARQUEE_SRC"
    fi
    tick=0
    [ -r "$MARQUEE_STATE" ] && tick=$(<"$MARQUEE_STATE")
    tick=$(( (tick + 1) % 100000 ))
    echo "$tick" > "$MARQUEE_STATE"

    slice_marquee() {
      local t="$1" w=22 pause=5
      local len=${#t}
      if [ "$len" -le "$w" ]; then
        printf '%s' "$t"
        return
      fi
      local span=$((len - w))
      local back_steps=$(( (span + 2) / 3 ))
      local period=$((span + back_steps + 2 * pause))
      local pos=$((tick % period))
      local idx=0
      if [ "$pos" -lt "$pause" ]; then
        idx=0
      elif [ "$pos" -lt $((pause + span)) ]; then
        idx=$((pos - pause))
      elif [ "$pos" -lt $((2 * pause + span)) ]; then
        idx=$span
      else
        local b=$((pos - (2 * pause + span)))
        idx=$((span - b * 3))
        [ "$idx" -lt 0 ] && idx=0
      fi
      printf '%s' "${t:$idx:$w}"
    }

    t_out=$(slice_marquee "$raw_title")
    a_out=$(slice_marquee "$album_src")
    # Escape backslashes and double quotes for JSON
    t_out=${t_out//\\/\\\\}; t_out=${t_out//\"/\\\"}
    a_out=${a_out//\\/\\\\}; a_out=${a_out//\"/\\\"}
    printf '{"title":"%s","album":"%s"}\n' "$t_out" "$a_out"
    ;;
  progress) get_progress_json ;;
  listen)
    emit_state() {
      local out
      out=$("$0" json)
      if [ -n "$out" ] && [ "$out" != "$last_json" ]; then
        last_json="$out"
        printf '%s\n' "$out"
        eww -c "$EWW_CFG" update music_progress="$(get_progress_json)" >/dev/null 2>&1 &
      fi
    }
    last_json=""
    emit_state
    while true; do
      while IFS= read -r line; do
        [[ "$line" == kdeconnect* ]] && continue
        while IFS= read -r -t 0.05 _extra; do :; done
        emit_state
      done < <(playerctl -a -F metadata --format '{{playerName}}|{{status}}|{{title}}|{{artist}}|{{album}}|{{mpris:artUrl}}' 2>/dev/null)
      sleep 1
    done
    ;;
  *)
    echo "Usage: $0 {status|title|artist|cover|percent|duration|seek|toggle|next|prev|json|progress|listen|marquee}"
    exit 1
    ;;
esac
