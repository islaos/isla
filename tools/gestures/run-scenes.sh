#!/usr/bin/env bash
# Plays the gesture scenes (scenes/*.steps) in a running isla sandbox and screenshots each end state for compare_report.py.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/gestures/run-scenes.sh [-o OUT] [--list] [ID ...]
#   Start the sandbox first with ISLA_DEV=1 (docs/sandbox.md). No ids: every scene, in file order.
#   OUT (default /tmp/gestures-compare/shell) gets shell-<id>.png, results.tsv (id, status, detail;
#   status ok, errors, unsupported or no-shot) and run.log. A failing step is recorded, never fatal.
#   ISLA_SANDBOX_BIN: the isla-sandbox command (default isla-sandbox on PATH; a checkout's build:
#   nix build .#isla-sandbox -o /tmp/sb, then ISLA_SANDBOX_BIN=/tmp/sb/bin/isla-sandbox).
# Before each scene the world is reset: buttons and modifiers let go, apps and views closed, the dev
# fakes cleared, isladevstate reset, DP-2 focused on workspace 2 (of 1 to 5, the mock's desk), the
# pointer parked at 1280,1000, then scenes/base.steps (the mock's data: media, weather, agenda,
# timer). The pointer is hidden (cursor:invisible in the sandbox compositor) so it never lands in a shot.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
# The libraries are checked on their own (shellcheck runs without -x here).
# shellcheck disable=SC1091
source "$here/lib/steps.sh"
# shellcheck disable=SC1091
source "$here/lib/world.sh"

out=/tmp/gestures-compare/shell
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

all_ids() { awk '$1 == "scene" { print $2 }' "${scene_files[@]}"; }
scene_body() { awk -v id="$1" 'FNR == 1 { on = 0 } $1 == "scene" { on = ($2 == id); next } on' "${scene_files[@]}"; }

if [ "$list" = 1 ]; then
  all_ids
  exit 0
fi
[ -n "${ISLA_SANDBOX:-}" ] || {
  echo "run-scenes: set ISLA_SANDBOX (isla-sandbox start prints it)" >&2
  exit 2
}
some=${#ids[@]}
[ "$some" -gt 0 ] || mapfile -t ids < <(all_ids)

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
world_init
known=" $(all_ids | tr '\n' ' ') "

for id in "${ids[@]}"; do
  if [[ $known != *" $id "* ]]; then
    printf '%s\tno-shot\tno such scene\n' "$id" >>"$results"
    continue
  fi
  echo "== $id" >&2
  step_begin "$id" "$out"
  rm -f "$out/shell-$id.png"
  world_reset
  while IFS= read -r -u 6 line; do step_run "$line"; done 6< <(scene_body "$id")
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

world_reset 2>/dev/null
echo "results: $results" >&2
