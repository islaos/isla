#!/usr/bin/env bash
# Plays the calendar mock's scenes (scenes/*.steps) in a running isla sandbox and screenshots each end state for compare_report.py.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/calendar/run-scenes.sh [-o OUT] [--list] [ID ...]
#   Start the sandbox with ISLA_DEV=1 ISLA_CALENDAR_FAKE=1 ISLA_CALENDAR_BASE=2026-10-06 and
#   ISLA_CALENDAR_BIN (README.md). No ids: all 66, in the mock's manifest order.
#   OUT (default /tmp/calendar-compare/shell) gets shell-<id>.png (DP-2 whole, 2560x1440),
#   results.tsv (id, status, detail; status ok, errors, unsupported or no-shot) and run.log.
#   A failing step is recorded, never fatal. ISLA_SANDBOX_BIN as in tools/gestures. A shell that
#   does not answer (a reload after a file change, a crash) is waited for 60 s, then restarted once.
# Each scene: the world reset (lib/world.sh: views and bubbles closed, the store and its fake helper
# back to the fixture, scenes/base.steps), the island's time set to the scene's `at`
# (lib/scene_meta.py reads it from the mock), then the scene's steps (lib/cal-steps.sh lists them).
# cal_base and the step_* globals come from the sourced libraries.
# shellcheck disable=SC2154
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
gestures=$here/../gestures
# The libraries are checked on their own (shellcheck runs without -x here).
# shellcheck disable=SC1091
source "$gestures/lib/steps.sh"
# shellcheck disable=SC1091
source "$here/lib/cal-steps.sh"
# shellcheck disable=SC1091
source "$here/lib/world.sh"

out=/tmp/calendar-compare/shell
list=0
ids=()
while [ $# -gt 0 ]; do
  case $1 in
  -o)
    out=$2
    shift
    ;;
  --list) list=1 ;;
  -h | --help)
    sed -n '2,13p' "$0"
    exit 0
    ;;
  *) ids+=("$1") ;;
  esac
  shift
done

scene_files=()
for f in "$here"/scenes/*.steps; do
  [ "$(basename "$f")" = base.steps ] || scene_files+=("$f")
done
declare -A at_of=()
while IFS=$'\t' read -r id _ at _; do at_of[$id]=$at; done < <(python3 "$here/lib/scene_meta.py" --base "$cal_base")
mapfile -t manifest < <(python3 "$here/lib/scene_meta.py" --base "$cal_base" | cut -f1)

scene_body() { awk -v id="$1" 'FNR == 1 { on = 0 } $1 == "scene" { on = ($2 == id); next } on' "${scene_files[@]}"; }

if [ "$list" = 1 ]; then
  printf '%s\n' "${manifest[@]}"
  exit 0
fi
[ -n "${ISLA_SANDBOX:-}" ] || {
  echo "run-scenes: set ISLA_SANDBOX (isla-sandbox start prints it)" >&2
  exit 2
}
cal_alive || {
  echo "run-scenes: the sandbox's shell does not answer isladevcalendar (ISLA_DEV=1? see \$ISLA_SANDBOX/quickshell.log)" >&2
  exit 3
}
some=${#ids[@]}
[ "$some" -gt 0 ] || ids=("${manifest[@]}")

mkdir -p "$out"
results="$out/results.tsv"
# A run of some ids keeps the other scenes' lines from earlier runs.
touch "$results"
if [ "$some" -gt 0 ]; then
  awk -F'\t' -v ids=" ${ids[*]} " 'index(ids, " " $1 " ") == 0' "$results" >"$results.keep"
  mv "$results.keep" "$results"
else
  : >"$results"
fi
cal_world_init

for id in "${ids[@]}"; do
  if [ -z "${at_of[$id]:-}" ]; then
    printf '%s\tno-shot\tno such scene in the mock\n' "$id" >>"$results"
    continue
  fi
  echo "== $id" >&2
  if ! cal_alive && { sbx restart >/dev/null 2>&1 || true; } && ! cal_alive; then
    printf '%s\tno-shot\tthe shell is not running, even after a restart (quickshell.log)\n' "$id" >>"$results"
    continue
  fi
  step_begin "$id" "$out"
  rm -f "$out/shell-$id.png"
  cal_world_reset
  body=$(scene_body "$id")
  [ -n "$body" ] || step_fail "no steps for $id"
  cal_ipc isladevclock set "${at_of[$id]}"
  while IFS= read -r -u 6 line; do cal_step "$line"; done 6<<<"$body"
  [ -s "$out/shell-$id.png" ] || step_shot shot
  step_release_all
  if [ -n "$step_unsupported" ]; then
    status=unsupported detail=$step_unsupported
  elif [ ! -s "$out/shell-$id.png" ]; then
    status=no-shot detail="${step_errors[*]:-}"
  elif [ ${#step_errors[@]} -gt 0 ]; then
    status=errors detail="${step_errors[*]}"
  else
    status=ok detail=""
  fi
  printf '%s\t%s\t%s\n' "$id" "$status" "${detail//$'\t'/ }" >>"$results"
done 2> >(tee -a "$out/run.log" >&2)

cal_world_reset 2>/dev/null
echo "results: $results" >&2
