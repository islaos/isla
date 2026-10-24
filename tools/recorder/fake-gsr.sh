#!/usr/bin/env bash
# A stand-in for gpu-screen-recorder in isla-sandbox, which has no KMS capture: ffmpeg encodes a test pattern of the asked size (VAAPI on the render node, else x264) until SIGINT.
#
# Usage: ISLA_GSR=tools/recorder/fake-gsr.sh (record.sh honours it only
# inside a sandbox), then gpu-screen-recorder's arguments: -w MONITOR or
# -w region -region WxH+X+Y, -a SOURCE (a 440 Hz tone stands for the
# microphone), -f FPS, -o FILE; the rest is ignored. A monitor's size
# comes from the sandbox's hyprctl. SIGINT ends it as it ends
# gpu-screen-recorder: the file is finalized and playable.
# To stay out of the island's way it runs under nice 19 at 30 fps at
# most, drawing a small pattern that the GPU scales to the asked size;
# without VAAPI it encodes with x264 at 1280 wide at most.
# ISLA_FAKE_GSR_FFMPEG is the ffmpeg to run (default: ffmpeg on PATH),
# ISLA_FAKE_GSR_LIBVA the VA driver directory (the iGPU's iHD, which the
# host may lack); ISLA_FAKE_GSR_FAIL=1 fails at start, as a recorder
# without an encoder.
set -u
target="" region="" out="" fps=60 audio=0
while [ $# -gt 0 ]; do
  case $1 in
  -w) target=$2 && shift ;;
  -region) region=$2 && shift ;;
  -o) out=$2 && shift ;;
  -f) fps=$2 && shift ;;
  -a) audio=1 && shift ;;
  -*) [ $# -gt 1 ] && shift ;;
  esac
  shift
done
if [ "${ISLA_FAKE_GSR_FAIL:-0}" = 1 ] || [ -z "$out" ]; then
  echo "gsr error: no encoder available (fake)" >&2
  exit 1
fi
if [ "$target" = region ]; then
  size=${region%%+*}
else
  size=$(hyprctl monitors -j 2>/dev/null | jq -r --arg m "$target" '.[] | select(.name == $m) | "\(.width)x\(.height)"')
fi
[[ $size == *x* ]] || size=1280x720
# Even sizes, as the encoders want.
w=${size%x*} h=${size#*x}
w=$((w / 2 * 2)) h=$((h / 2 * 2))
[ "$fps" -gt 30 ] 2>/dev/null && fps=30
ffmpeg=(nice -n 19 "${ISLA_FAKE_GSR_FFMPEG:-ffmpeg}")
[ -n "${ISLA_FAKE_GSR_LIBVA:-}" ] && export LIBVA_DRIVERS_PATH=$ISLA_FAKE_GSR_LIBVA LIBVA_DRIVER_NAME=iHD
input=(-hide_banner -nostdin -loglevel error -re -f lavfi -i "testsrc2=size=320x180:rate=$fps")
[ "$audio" = 1 ] && input+=(-f lavfi -i "sine=frequency=440:sample_rate=48000")
sound=()
[ "$audio" = 1 ] && sound=(-c:a aac -b:a 128k)
if [ -e /dev/dri/renderD128 ] &&
  "${ffmpeg[@]}" -hide_banner -loglevel quiet -vaapi_device /dev/dri/renderD128 -f lavfi -i "testsrc2=size=64x64" \
    -frames:v 1 -vf format=nv12,hwupload -c:v h264_vaapi -f null - 2>/dev/null; then
  exec "${ffmpeg[@]}" -vaapi_device /dev/dri/renderD128 "${input[@]}" -vf "format=nv12,hwupload,scale_vaapi=w=$w:h=$h" \
    -c:v h264_vaapi "${sound[@]}" -movflags +faststart -y "$out"
fi
[ "$w" -gt 1280 ] && h=$((h * 1280 / w / 2 * 2)) w=1280
exec "${ffmpeg[@]}" "${input[@]}" -vf "scale=$w:$h" -c:v libx264 -preset ultrafast -pix_fmt yuv420p "${sound[@]}" \
  -movflags +faststart -y "$out"
