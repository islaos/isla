#!/usr/bin/env bash
# A stand-in for pw-dump and pw-cli's set-param Profile for the sandbox, whose PipeWire has no sound cards: two cards with their profiles and a running output over a real host's graph, a profile change kept, every call logged.
#
# Usage: ISLA_PW_DUMP=tools/audio/fake-pw-cards.sh and
# ISLA_PW_CLI=tools/audio/fake-pw-cards.sh. Without arguments it prints
# what pw-dump would for the cards (their Device objects) and one running
# sink (its Node, with the rate it plays at: the sandbox PipeWire's
# clock.force-rate when one is set, else 48000), followed by the rest of
# a real host's graph (isla-system's scrubbed fixture, about 120 objects
# and 270 KB, its own sound cards and the objects sharing these ids left
# out; ISLA_FAKE_PW_GRAPH names another file of one object per line, empty
# for none); with `set-param ID Profile JSON` it takes the profile's
# index, as pw-cli does. State (the profile of each card, calls.log) lives
# in ${ISLA_FAKE_PW_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-pw-cards}; a
# file `fail` there makes the next set-param fail, once.
set -euo pipefail

dir="${ISLA_FAKE_PW_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-pw-cards}"
mkdir -p "$dir"
printf '%s %s\n' "$(date +%T.%3N)" "$*" >>"$dir/calls.log"

# The profile in use of card $1, or its default $2.
current() {
  if [[ -f "$dir/card-$1" ]]; then cat "$dir/card-$1"; else printf '%s' "$2"; fi
}

if [[ ${1:-} == set-param ]]; then
  [[ ${3:-} == Profile ]] || exit 1
  if [[ -f "$dir/fail" ]]; then
    rm -f "$dir/fail"
    echo "Error: \"set-param\" failed" >&2
    exit 1
  fi
  index=$(printf '%s' "${4:-}" | sed -n 's/.*"index"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p')
  [[ -n $index ]] || exit 1
  printf '%s' "$index" >"$dir/card-$2"
  exit 0
fi

# One profile: index, name, description, available.
profile() {
  printf '{"index":%s,"name":"%s","description":"%s","available":"%s","priority":%s}' "$1" "$2" "$3" "$4" "$((100 - $1))"
}

# One Device object: id, description, current profile, then its profiles.
device() {
  local id=$1 description=$2 now=$3
  shift 3
  local list
  list=$(
    IFS=,
    printf '%s' "$*"
  )
  printf '{"id":%s,"type":"PipeWire:Interface:Device","info":{"props":{"device.description":"%s","media.class":"Audio/Device","device.api":"alsa"},"params":{"EnumProfile":[%s],"Profile":[{"index":%s}]}}}' \
    "$id" "$description" "$list" "$now"
}

builtin=$(device 41 "Built-in Audio" "$(current 41 1)" \
  "$(profile 0 off Off yes)" \
  "$(profile 1 output:analog-stereo 'Analog Stereo Output' yes)" \
  "$(profile 2 output:analog-stereo+input:analog-stereo 'Analog Stereo Duplex' yes)" \
  "$(profile 3 output:hdmi-stereo 'Digital Stereo (HDMI) Output' no)" \
  "$(profile 4 pro-audio 'Pro Audio' yes)")
headset=$(device 52 "USB Headset" "$(current 52 1)" \
  "$(profile 0 off Off yes)" \
  "$(profile 1 output:analog-stereo+input:mono-fallback 'Analog Stereo Output + Mono Input' yes)" \
  "$(profile 2 input:mono-fallback 'Mono Input' yes)")
# The running sink plays at the forced rate, as PipeWire would.
rate=$({ pw-metadata -n settings 2>/dev/null || true; } | sed -n "s/.*key:'clock.force-rate' value:'\([0-9]*\)'.*/\1/p")
[[ ${rate:-0} -gt 0 ]] || rate=48000
sink=$(printf '{"id":61,"type":"PipeWire:Interface:Node","info":{"state":"running","props":{"media.class":"Audio/Sink","node.name":"alsa_output.builtin"},"params":{"Format":[{"mediaType":"audio","mediaSubtype":"raw","format":"S32LE","rate":%s,"channels":2}]}}}' "$rate")
# The real graph behind them, without its own cards or these three ids.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
graph=${ISLA_FAKE_PW_GRAPH-$here/../../packages/isla-system/src/audio/tests/fixtures/pw-dump.jsonl}
rest=""
if [[ -n $graph ]]; then
  rest=$(grep -v -e '"media.class":"Audio/Device"' -e '^{"id":\(41\|52\|61\),' "$graph" | paste -sd, -)
fi
printf '[%s,%s,%s%s]\n' "$builtin" "$headset" "$sink" "${rest:+,$rest}"
