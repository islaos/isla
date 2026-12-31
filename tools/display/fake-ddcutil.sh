#!/usr/bin/env bash
# A stand-in for ddcutil (2.x output) for the sandbox: detect per monitor, slow or failing on demand, logging every call.
#
# Usage: ISLA_DDCUTIL=tools/display/fake-ddcutil.sh, then `detect --brief`.
#   The monitors' controls are isla-system's fake monitor, which shares this
#   directory: ${ISLA_FAKE_DDCUTIL_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-ddcutil}.
#   Each knob is a file there (read on every call, so a running sandbox
#   can change it: echo DP-4 >"$dir/dead"), else its environment variable:
#   displays  ISLA_FAKE_DDCUTIL_DISPLAYS  connector:bus pairs (default "DP-2:4 DP-4:6")
#   dead      ISLA_FAKE_DDCUTIL_DEAD      connectors that do not answer DDC/CI ("DP-4")
#   detect    ISLA_FAKE_DDCUTIL_DETECT    seconds detect takes (default 1.5)
#   fail      ISLA_FAKE_DDCUTIL_FAIL      1: detect fails, as without i2c access
#   isla-system reads its own knobs there:
#   basic     ISLA_FAKE_DDCUTIL_BASIC     buses that answer only brightness and contrast ("4")
#   refuse    ISLA_FAKE_DDCUTIL_REFUSE    control ids whose writes are dropped ("contrast")
#   delay     ISLA_FAKE_DDCUTIL_DELAY     seconds per request (0.1 in the sandbox)
#   calls.log has one line per call start and end, and OVERLAP when a detect
#   (which probes every bus) and a request of isla-system shared a bus.
set -euo pipefail

dir="${ISLA_FAKE_DDCUTIL_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-ddcutil}"
mkdir -p "$dir"

# A knob: its file in $dir, else the environment variable, else the default.
knob() {
  if [[ -f "$dir/$1" ]]; then cat "$dir/$1"; else printf '%s' "${2:-$3}"; fi
}
displays="$(knob displays "${ISLA_FAKE_DDCUTIL_DISPLAYS:-}" "DP-2:4 DP-4:6")"
dead=" $(knob dead "${ISLA_FAKE_DDCUTIL_DEAD:-}" "") "
detect_delay="$(knob detect "${ISLA_FAKE_DDCUTIL_DETECT:-}" 1.5)"
fail="$(knob fail "${ISLA_FAKE_DDCUTIL_FAIL:-}" "")"

log() { printf '%s %s %s\n' "$(date +%s%3N)" "$$" "$*" >>"$dir/calls.log"; }

cmd=""
while (($#)); do
  case "$1" in
  -*) shift ;;
  *)
    cmd="${cmd:-$1}"
    shift
    ;;
  esac
done

log "start $cmd"
trap 'log "end $cmd"' EXIT

if [[ "$fail" == 1 ]]; then
  echo "No /dev/i2c devices exist." >&2
  echo "ddcutil requires module i2c-dev." >&2
  exit 1
fi
if [[ "$cmd" != detect ]]; then
  echo "Unrecognized command: $cmd" >&2
  exit 1
fi

# The buses whose locks this detect took, freed as it ends.
held=()
unlock() {
  local b
  for b in "${held[@]}"; do rmdir "$dir/lock-$b" 2>/dev/null || true; done
  log "end detect"
}
trap unlock EXIT

# Takes every bus's lock while it probes, as ddcutil's detect does.
for pair in $displays; do
  if mkdir "$dir/lock-${pair#*:}" 2>/dev/null; then held+=("${pair#*:}"); else log "OVERLAP bus=${pair#*:} (detect)"; fi
done
sleep "$detect_delay"

n=0
for pair in $displays; do
  conn="${pair%%:*}" b="${pair#*:}"
  if [[ "$dead" == *" $conn "* ]]; then
    printf 'Invalid display\n   I2C bus:  /dev/i2c-%s\n   DRM_connector:           card1-%s\n   EDID synopsis:\n      Mfg id:               ISL - Isla\n      Model:                Sandbox %s\n   DDC communication failed\n\n' "$b" "$conn" "$conn"
  else
    n=$((n + 1))
    printf 'Display %s\n   I2C bus:  /dev/i2c-%s\n   DRM_connector:           card1-%s\n   Monitor:                 ISL:Sandbox %s:%s\n\n' "$n" "$b" "$conn" "$conn" "$b"
  fi
done
