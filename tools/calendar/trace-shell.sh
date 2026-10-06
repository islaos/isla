#!/usr/bin/env bash
# Plays named calendar motions (motions.steps) in a running isla sandbox while isladevtrace records DP-2's deck on every frame.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/calendar/trace-shell.sh [--list] [MOTION ...]
#   No motion: every "motion" of motions.steps (aliases reuse their source's trace). Each writes
#   /tmp/calendar-compare/traces/shell-MOTION.jsonl (TRACE_DIR): one JSON object per frame, the
#   fields of `isladev deckState` (w, h, r, key, openView, bubbles, ...) plus ms since the trace
#   started. The world is reset first like run-scenes.sh (lib/world.sh); the steps before "trace"
#   run untraced. ISLA_SANDBOX_BIN as in tools/gestures.
# Then: tools/calendar/trace-mock.sh SCENE and tools/calendar/compare_traces.py.
# step_errors comes from the sourced libraries.
# shellcheck disable=SC2154
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
# The libraries are checked on their own (shellcheck runs without -x here).
# shellcheck disable=SC1091
source "$here/../gestures/lib/steps.sh"
# shellcheck disable=SC1091
source "$here/lib/cal-steps.sh"
# shellcheck disable=SC1091
source "$here/lib/world.sh"

motions=$here/motions.steps
dir=${TRACE_DIR:-/tmp/calendar-compare/traces}
if [ "${1:-}" = --list ]; then
  awk '$1 == "motion" || $1 == "alias" { print $2 }' "$motions"
  exit 0
fi
[ -n "${ISLA_SANDBOX:-}" ] || {
  echo "trace-shell: set ISLA_SANDBOX (isla-sandbox start prints it)" >&2
  exit 2
}
names=("$@")
[ ${#names[@]} -gt 0 ] || mapfile -t names < <(awk '$1 == "motion" { print $2 }' "$motions")

# One motion: its trace file, or 1 with a message.
trace_one() {
  local motion=$1 out="$dir/shell-$1.jsonl" body line traced=0 frames=""
  body=$(awk -v m="$motion" '$1 == "motion" || $1 == "alias" || $1 == "mock" { on = ($1 == "motion" && $2 == m); next } on' "$motions")
  grep -qx trace <<<"$body" || {
    echo "trace-shell: no motion $motion (--list; an alias is traced by its source)" >&2
    return 1
  }
  rm -f "$out"
  step_begin "trace-$motion" "$dir"
  cal_world_reset
  while IFS= read -r -u 6 line; do
    if [ "$line" = trace ]; then
      step_run "ipc isladevtrace start DP-2 $out"
      traced=1
      continue
    fi
    cal_step "$line"
  done 6<<<"$body"
  [ "$traced" = 1 ] && frames=$(sbx qs ipc call isladevtrace stop)
  step_release_all
  if [ ! -s "$out" ]; then
    echo "trace-shell: $motion: no trace written (is ISLA_DEV=1 set and TraceDev loaded?)" >&2
    return 1
  fi
  echo "$out ${frames:-0} frames${step_errors[*]:+, step errors: ${step_errors[*]}}"
}

mkdir -p "$dir"
cal_world_init
fail=0
for m in "${names[@]}"; do trace_one "$m" || fail=1; done
cal_world_reset 2>/dev/null
exit $fail
