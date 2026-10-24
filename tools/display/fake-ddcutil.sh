#!/usr/bin/env bash
# A stand-in for ddcutil (2.x output) for the sandbox: detect, getvcp 10 and setvcp 10 per monitor, slow or failing on demand, logging every call.
#
# Usage: ISLA_DDCUTIL=tools/display/fake-ddcutil.sh, then the commands ddcutil takes.
#   State (levels, calls.log) lives in ${ISLA_FAKE_DDCUTIL_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-ddcutil}.
#   Each knob is a file there (read on every call, so a running sandbox
#   can change it: echo DP-4 >"$dir/dead"), else its environment variable:
#   displays  ISLA_FAKE_DDCUTIL_DISPLAYS  connector:bus pairs (default "DP-2:4 DP-4:6")
#   dead      ISLA_FAKE_DDCUTIL_DEAD      connectors that do not answer DDC/CI ("DP-4")
#   max       ISLA_FAKE_DDCUTIL_MAX       connector:maximum pairs, default 100 ("DP-4:255")
#   garble    ISLA_FAKE_DDCUTIL_GARBLE    connectors whose getvcp exits 0 with output that does not parse
#   delay     ISLA_FAKE_DDCUTIL_DELAY     seconds per getvcp or setvcp (default 0.2)
#   detect    ISLA_FAKE_DDCUTIL_DETECT    seconds detect takes (default 1.5)
#   fail      ISLA_FAKE_DDCUTIL_FAIL      1: every command fails, as without i2c access
#   failonce  (file only)                 a command name (setvcp, getvcp): its next call fails, once
#   Levels are raw values (level-<bus>). calls.log has one line per call
#   start and end, and OVERLAP when two commands (detect included, which
#   probes every bus) ran on one bus at once.
set -euo pipefail

dir="${ISLA_FAKE_DDCUTIL_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-ddcutil}"
mkdir -p "$dir"

# A knob: its file in $dir, else the environment variable, else the default.
knob() {
    if [[ -f "$dir/$1" ]]; then cat "$dir/$1"; else printf '%s' "${2:-$3}"; fi
}
displays="$(knob displays "${ISLA_FAKE_DDCUTIL_DISPLAYS:-}" "DP-2:4 DP-4:6")"
dead=" $(knob dead "${ISLA_FAKE_DDCUTIL_DEAD:-}" "") "
maxes=" $(knob max "${ISLA_FAKE_DDCUTIL_MAX:-}" "") "
garble=" $(knob garble "${ISLA_FAKE_DDCUTIL_GARBLE:-}" "") "
delay="$(knob delay "${ISLA_FAKE_DDCUTIL_DELAY:-}" 0.2)"
detect_delay="$(knob detect "${ISLA_FAKE_DDCUTIL_DETECT:-}" 1.5)"
fail="$(knob fail "${ISLA_FAKE_DDCUTIL_FAIL:-}" "")"

log() { printf '%s %s %s\n' "$(date +%T.%3N)" "$$" "$*" >>"$dir/calls.log"; }

bus="" cmd="" args=()
while (($#)); do
    case "$1" in
    --bus | -b)
        bus="$2"
        shift 2
        ;;
    --brief | --noverify | --terse | -t) shift ;;
    -*) shift ;;
    *)
        if [[ -z "$cmd" ]]; then cmd="$1"; else args+=("$1"); fi
        shift
        ;;
    esac
done

log "start $cmd bus=$bus ${args[*]:-}"
trap 'log "end $cmd bus=$bus"' EXIT

if [[ -f "$dir/failonce" && "$(cat "$dir/failonce")" == "$cmd" ]]; then
    rm -f "$dir/failonce"
    echo "DDC communication failed" >&2
    exit 1
fi
if [[ "$fail" == 1 ]]; then
    echo "No /dev/i2c devices exist." >&2
    echo "ddcutil requires module i2c-dev." >&2
    exit 1
fi

# The connector on a bus, "" for none.
connector() {
    local pair
    for pair in $displays; do
        [[ "${pair#*:}" == "$1" ]] && echo "${pair%%:*}" && return
    done
    true
}

# A connector's maximum (100 unless set).
max_of() {
    local pair
    for pair in $maxes; do
        [[ "${pair%%:*}" == "$1" ]] && echo "${pair#*:}" && return
    done
    echo 100
}

unlock_all() {
    local pair
    for pair in $displays; do rmdir "$dir/lock-${pair#*:}" 2>/dev/null || true; done
    log "end detect"
}

# Takes every bus's lock while it probes, as ddcutil's detect does.
detect() {
    local pair n=0 conn b
    for pair in $displays; do
        b="${pair#*:}"
        if ! mkdir "$dir/lock-$b" 2>/dev/null; then log "OVERLAP bus=$b (detect)"; fi
    done
    trap unlock_all EXIT
    sleep "$detect_delay"
    for pair in $displays; do
        conn="${pair%%:*}" b="${pair#*:}"
        if [[ "$dead" == *" $conn "* ]]; then
            printf 'Invalid display\n   I2C bus:  /dev/i2c-%s\n   DRM_connector:           card1-%s\n   EDID synopsis:\n      Mfg id:               ISL - Isla\n      Model:                Sandbox %s\n   DDC communication failed\n\n' "$b" "$conn" "$conn"
        else
            n=$((n + 1))
            printf 'Display %s\n   I2C bus:  /dev/i2c-%s\n   DRM_connector:           card1-%s\n   Monitor:                 ISL:Sandbox %s:%s\n\n' "$n" "$b" "$conn" "$conn" "$b"
        fi
    done
}

# One command on one bus at a time: a second one logs OVERLAP.
vcp() {
    local conn
    conn="$(connector "$bus")"
    if [[ -z "$conn" || "$dead" == *" $conn "* ]]; then
        sleep "$delay"
        echo "Display not found" >&2
        exit 1
    fi
    if ! mkdir "$dir/lock-$bus" 2>/dev/null; then log "OVERLAP bus=$bus"; fi
    trap 'rmdir "$dir/lock-$bus" 2>/dev/null; log "end $cmd bus=$bus"' EXIT
    sleep "$delay"
    local file="$dir/level-$bus" level max
    max="$(max_of "$conn")"
    [[ -f "$file" ]] || echo $(((bus == 4 ? 72 : 64) * max / 100)) >"$file"
    if [[ "$cmd" == setvcp ]]; then
        [[ "${args[0]:-}" == 10 && "${args[1]:-}" =~ ^[0-9]+$ ]] || {
            echo "Invalid setvcp arguments" >&2
            exit 1
        }
        echo "${args[1]}" >"$file"
        return
    fi
    if [[ "$garble" == *" $conn "* ]]; then
        echo "VCP 10 ERR"
        return
    fi
    read -r level <"$file"
    echo "VCP 10 C $level $max"
}

case "$cmd" in
detect) detect ;;
getvcp | setvcp) vcp ;;
*)
    echo "Unrecognized command: $cmd" >&2
    exit 1
    ;;
esac
