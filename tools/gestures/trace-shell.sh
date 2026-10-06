#!/usr/bin/env bash
# Plays a named motion (motions.steps) in a running isla sandbox while isladevtrace records DP-2's deck on every frame.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/gestures/trace-shell.sh [--list] MOTION [OUT]
#   Motions: drag-settle, wheel, click-open, idle-collapse, ws-flash, bubble-detach, bubble-open,
#   bubble-close, bubble-merge, ear-enter, ear-exit, notif-in, notif-out (motions.steps).
#   OUT defaults to /tmp/gestures-compare/traces/shell-MOTION.jsonl: one JSON object per frame, the
#   fields of `isladev deckState` (w, h, r, key, openView, bubbles = deck.bubbles.trace(), ...) plus
#   ms since the trace started. The world is reset first like run-scenes.sh (lib/world.sh); the
#   steps before "trace" run untraced. ISLA_SANDBOX_BIN as in run-scenes.sh.
# Then: tools/gestures/trace-mock.sh SCENE and tools/gestures/compare_traces.py MOTION.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
# The libraries are checked on their own (shellcheck runs without -x here).
# shellcheck disable=SC1091
source "$here/lib/steps.sh"
# shellcheck disable=SC1091
source "$here/lib/world.sh"

motions=$here/motions.steps
if [ "${1:-}" = --list ]; then
  awk '$1 == "motion" { print $2 }' "$motions"
  exit 0
fi
motion=${1:?usage: trace-shell.sh [--list] MOTION [OUT]}
out=${2:-/tmp/gestures-compare/traces/shell-$motion.jsonl}
[ -n "${ISLA_SANDBOX:-}" ] || {
  echo "trace-shell: set ISLA_SANDBOX (isla-sandbox start prints it)" >&2
  exit 2
}
body=$(awk -v m="$motion" '$1 == "motion" { on = ($2 == m); next } on' "$motions")
grep -qx trace <<<"$body" || {
  echo "trace-shell: no motion $motion (--list)" >&2
  exit 2
}

mkdir -p "$(dirname "$out")"
rm -f "$out"
step_begin "trace-$motion" "$(dirname "$out")"
world_init
world_reset
traced=0
while IFS= read -r -u 6 line; do
  if [ "$line" = trace ]; then
    step_run "ipc isladevtrace start DP-2 $out"
    traced=1
    continue
  fi
  step_run "$line"
done 6<<<"$body"
[ "$traced" = 1 ] && frames=$(sbx qs ipc call isladevtrace stop)
errors=${step_errors[*]:-}
step_release_all
world_reset 2>/dev/null
if [ ! -s "$out" ]; then
  echo "trace-shell: no trace written (is ISLA_DEV=1 set and TraceDev loaded?)" >&2
  exit 1
fi
echo "$out ${frames:-0} frames${errors:+, step errors: $errors}"
