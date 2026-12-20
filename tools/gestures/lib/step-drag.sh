# Isla gestures scene drags: the input helper's line and the eased drag step; sourced by steps.sh.
# step_point, step_fail, sbx and step_pressed are its globals.
# shellcheck shell=bash disable=SC2154,SC2034

# Direct line to the input helper, held for a whole drag so its moves
# keep their timing (isla-sandbox spawns hyprctl for every move).
input_open() {
  exec 7>"$ISLA_SANDBOX/input.lock" 8<>"$ISLA_SANDBOX/input.in" 9<>"$ISLA_SANDBOX/input.out"
  flock 7
}
input_send() {
  local reply
  echo "$*" >&8
  read -r -t 5 reply <&9 && [ "$reply" = ok ]
}
input_close() {
  flock -u 7
  exec 7>&- 8>&- 9>&-
}

# The layout's extent, which absolute motion is a fraction of.
step_extent() {
  sbx hyprctl monitors -j | python3 -c 'import json,sys; m=json.load(sys.stdin); print(max(o["x"]+o["width"] for o in m), max(o["y"]+o["height"] for o in m))'
}

# drag P0 P1 MS [hold]: eased in and out like the mock's K.drag.
step_drag() {
  local a b ms=$3 hold=${4:-} ext n dt x y
  if ! a=$(step_point "$1") || ! b=$(step_point "$2"); then
    step_fail "drag: cannot resolve $1 or $2"
    return
  fi
  ext=$(step_extent)
  n=$((ms / 16 > 2 ? ms / 16 : 2))
  dt=$(awk -v ms="$ms" -v n="$n" 'BEGIN { printf "%.3f", ms / n / 1000 }')
  input_open
  if ! input_send motion "$a" "$ext" || ! input_send button left press; then
    step_fail "drag: input helper refused"
  fi
  step_pressed=left
  sleep 0.05
  while read -r x y; do
    input_send motion "$x" "$y" "$ext"
    sleep "$dt"
  done < <(awk -v a="$a" -v b="$b" -v n="$n" 'BEGIN {
    split(a, p, " "); split(b, q, " ")
    for (i = 1; i <= n; i++) { k = i / n; e = k < 0.5 ? 4 * k * k * k : 1 - (-2 * k + 2) ^ 3 / 2
      printf "%d %d\n", p[1] + (q[1] - p[1]) * e, p[2] + (q[2] - p[2]) * e } }')
  if [ -z "$hold" ]; then
    input_send button left release
    step_pressed=""
  fi
  input_close
}
