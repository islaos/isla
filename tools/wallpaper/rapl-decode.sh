#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
# Measures what decoding a video wallpaper costs: CPU package watts (RAPL), the player's CPU and the GPU's power per clip, software against NVDEC, headless.
#
# tools/wallpaper/rapl-decode.sh [--no-rapl | --print-sudo] [--device MINOR] [--settle S] [--window S]
#
# Run it as yourself, never as root. The only thing run as root is
# `sudo /run/current-system/sw/bin/cat` of exactly
# /sys/class/powercap/intel-rapl:0/energy_uj and max_energy_range_uj (sudo
# asks for the password once at the start). Everything else (the nix
# builds, the test clips, the player and its headless client, /proc,
# nvidia-smi, the output) is the user's. --no-rapl skips the energy reads;
# --print-sudo prints the sudo command it would run and skips them too.
# Each run: the player plays one clip at 2560x1440 for a settle, then a
# RAPL window (package watts, player CPU), then a GPU phase sampling
# nvidia-smi every 2 s (apart from the window: nvidia-smi disturbs pacing).
# An idle baseline (no player) runs first. Prints a table and writes JSON.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo=$(cd "$here/../.." && pwd)
rapl=1 device="" settle=5 window=20 gpuphase=10
while [ $# -gt 0 ]; do
  case $1 in
  --no-rapl) rapl=0 ;;
  --print-sudo) rapl=print ;;
  --device) device=${2:?} && shift ;;
  --settle) settle=${2:?} && shift ;;
  --window) window=${2:?} && shift ;;
  *) echo "usage: rapl-decode.sh [--no-rapl | --print-sudo] [--device MINOR] [--settle S] [--window S]" >&2 && exit 2 ;;
  esac
  shift
done
if [ "$(id -u)" = 0 ]; then
  echo "rapl-decode: run it as yourself; it uses sudo for the energy reads only" >&2
  exit 2
fi

# shellcheck source=lib/rapl-measure.sh
source "$here/lib/rapl-measure.sh"

guard
[ -n "$device" ] || for v in /sys/class/drm/renderD*/device/vendor; do
  [ "$(cat "$v")" = 0x10de ] && device=$(basename "$(dirname "$(dirname "$v")")") && device=${device#renderD} && break
done
[ -n "$device" ] || { echo "rapl-decode: no NVIDIA render node; pass --device" >&2 && exit 2; }

scratch=$(mktemp -d /tmp/isla-player-rapl.XXXXXX)
trap 'pkill -f "isla-wallpaper-headless .*$scratch" 2>/dev/null || true; rm -rf "$scratch"' EXIT
out=$(mktemp /tmp/isla-player-rapl-XXXXXX.json)

echo "rapl-decode: building the player and its client"
mapfile -t built < <(nix build --no-link --print-out-paths --max-jobs 2 --cores 6 \
  "$repo#isla-wallpaper-player" "$repo#isla-wallpaper-player.headless")
player=${built[0]}/bin/isla-wallpaper-player
headless=${built[1]}/bin/isla-wallpaper-headless
ffmpeg=$(nix build --no-link --print-out-paths --inputs-from "$repo" nixpkgs-isla#ffmpeg.bin)/bin

echo "rapl-decode: making the test clips in $scratch"
specs=(1920x1080:30:h264 2560x1440:30:h264 2560x1440:60:h264 2560x1440:30:vp9 3840x2160:30:h264 3840x2160:30:hevc)
PATH="$ffmpeg:$PATH" bash "$repo/packages/isla-wallpaper-player/tools/make-clips.sh" "$scratch" "${specs[@]}" >/dev/null
ask_sudo

# One run: label, decoder, clip ("" for the idle baseline). Prints a JSON object.
run() {
  local label=$1 decoder=$2 clip=$3 pid="" hpid=""
  guard
  if [ -n "$clip" ]; then
    LD_LIBRARY_PATH=/run/opengl-driver/lib "$headless" --device "$device" --decoder "$decoder" \
      --size 2560x1440 --seconds $((settle + window + gpuphase + 2)) "$player" "$clip" >"$scratch/$label-$decoder.log" 2>&1 &
    hpid=$!
    sleep 1
    pid=$(pgrep -P "$hpid" || true)
  fi
  sleep "$settle"
  local e0 t0 e1 t1
  e0=$(energy_uj) t0=$([ -n "$pid" ] && ticks "$pid" || echo 0)
  sleep "$window"
  e1=$(energy_uj) t1=$([ -n "$pid" ] && ticks "$pid" || echo 0)
  local gpu cpu
  gpu=$(gpu_sample)
  cpu=$(awk -v d=$((t1 - t0)) -v hz="$(getconf CLK_TCK)" -v s="$window" 'BEGIN { printf "%.1f", 100 * d / hz / s }')
  [ -n "$hpid" ] && wait "$hpid" || true
  printf '{"run": "%s", "decoder": "%s", "package_w": %s, "player_cpu": %s, "gpu_w": %s, "pstate": %s}\n' \
    "$label" "$decoder" "$(watts "$e0" "$e1")" "$cpu" "${gpu% *}" "${gpu#* }"
}

results=()
results+=("$(run idle none "")")
for spec in "${specs[@]}"; do
  IFS=: read -r size fps codec <<<"$spec"
  ext=mp4
  [ "$codec" = vp9 ] && ext=webm
  clip="$scratch/t${size}-${fps}-${codec}.$ext"
  for decoder in cpu gpu; do
    results+=("$(run "${size}-${fps}fps-${codec}" "$decoder" "$clip")")
  done
done

{
  echo "["
  printf '%s\n' "${results[@]}" | sed '$!s/$/,/'
  echo "]"
} >"$out"
printf '%-24s %-5s %10s %10s %8s %7s\n' run decoder package_W player_CPU% gpu_W pstate
for r in "${results[@]}"; do
  echo "$r" | sed -E 's/[{}"]//g; s/[a-z_]+: //g' | awk -F', ' '{ printf "%-24s %-5s %10s %10s %8s %7s\n", $1, $2, $3, $4, $5, $6 }'
done
echo "rapl-decode: $out"
