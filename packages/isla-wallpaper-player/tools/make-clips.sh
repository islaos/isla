#!/usr/bin/env bash
# Makes the player's test clips with ffmpeg: testsrc2, nine colour patches and a 12-bit frame counter in three stripes, BT.709 limited.
#
# make-clips.sh OUT_DIR [SPEC...]; a SPEC is WIDTHxHEIGHT:FPS:CODEC[:SECONDS]
# (codec h264, hevc, vp8, vp9 or av1). Writes OUT_DIR/t<W>x<H>-<FPS>-<CODEC>.<mp4|webm>
# and skips clips already there. The headless client's --check reads the
# counter and the patches back (tools/headless/check.cpp), at any size: the
# layout is drawn relative to a 2560x1440 frame.
set -euo pipefail

out=${1:?usage: make-clips.sh OUT_DIR [WIDTHxHEIGHT:FPS:CODEC[:SECONDS]...]}
shift
specs=("$@")
[ ${#specs[@]} -gt 0 ] || specs=(2560x1440:30:h264 2560x1440:60:h264 1920x1080:30:vp9 640x360:30:h264)
mkdir -p "$out"

# The filter graph for a WxH frame: patches, then the three counter stripes.
filters() {
  local w=$1 h=$2 vf="format=rgb24" k y b
  local cols=(0xFF0000 0x00FF00 0x0000FF 0xFFFFFF 0x000000 0xFFFF00 0x00FFFF 0xFF00FF 0x808080)
  sx() { echo $(($1 * w / 2560)); }
  sy() { echo $(($1 * h / 1440)); }
  for k in "${!cols[@]}"; do
    vf+=",drawbox=x=$(sx $((40 + k * 160))):y=$(sy 80):w=$(sx 140):h=$(sy 120):color=${cols[$k]}:t=fill"
  done
  local bw=$((w / 12)) sh pad
  sh=$(sy 40)
  pad=$((sh / 6 > 1 ? sh / 6 : 1))
  for y in 0 $((h / 2 - sh / 2)) $((h - sh)); do
    vf+=",drawbox=x=0:y=$y:w=$w:h=$sh:color=black:t=fill"
    for b in $(seq 0 11); do
      vf+=",drawbox=x=$((b * bw + bw / 16)):y=$((y + pad)):w=$((bw - bw / 8)):h=$((sh - 2 * pad)):color=white:t=fill"
      vf+=":enable='gte(mod(floor(n/$((1 << b)))\\,2)\\,1)'"
    done
  done
  echo "$vf,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p"
}

encoder() {
  case $1 in
  h264) echo "-c:v libx264 -preset fast -crf 18 -threads 4" ;;
  hevc) echo "-c:v libx265 -preset fast -crf 20 -tag:v hvc1 -x265-params log-level=error:pools=4" ;;
  vp8) echo "-c:v libvpx -b:v 8M -deadline realtime -cpu-used 8 -threads 4" ;;
  vp9) echo "-c:v libvpx-vp9 -b:v 8M -deadline realtime -cpu-used 8 -row-mt 1 -threads 4" ;;
  av1) echo "-c:v libsvtav1 -preset 10 -crf 35" ;;
  *) echo "make-clips: unknown codec $1" >&2 && return 1 ;;
  esac
}

for spec in "${specs[@]}"; do
  IFS=: read -r size fps codec secs <<<"$spec"
  w=${size%x*} h=${size#*x} secs=${secs:-4}
  ext=mp4
  case $codec in vp8 | vp9) ext=webm ;; esac
  file="$out/t${w}x${h}-${fps}-${codec}.$ext"
  [ -s "$file" ] && continue
  read -ra enc <<<"$(encoder "$codec")"
  # SVT_LOG=1: SVT-AV1's errors only, not its configuration banner.
  SVT_LOG=1 nice -n 10 ionice -c2 -n7 ffmpeg -hide_banner -loglevel error -y -f lavfi \
    -i "testsrc2=s=${w}x${h}:r=$fps:d=$secs" -vf "$(filters "$w" "$h")" "${enc[@]}" \
    -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv "$file"
  echo "$file"
done
