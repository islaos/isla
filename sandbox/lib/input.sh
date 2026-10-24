# isla-sandbox virtual input: start the helper (input.c) behind two FIFOs and
# send it pointer, button, wheel and key commands.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

# A pointer and a keyboard that stay plugged in, so the seat keeps both
# capabilities (see input.c); commands go in and replies come out of
# two FIFOs, opened read-write so neither end blocks.
start_input_helper() {
  mkfifo "$sandbox/input.in" "$sandbox/input.out"
  in_sandbox setsid "$(resolve isla-sandbox-input)" <>"$sandbox/input.in" 1<>"$sandbox/input.out" 2>"$sandbox/input.log" &
}

# One command to the input helper, waiting for its reply; the lock keeps
# concurrent callers from reading each other's replies.
input_cmd() {
  local reply
  exec 3>"$sandbox/input.lock" 4<>"$sandbox/input.in" 5<>"$sandbox/input.out"
  flock 3
  echo "$*" >&4
  read -r -t "${input_timeout:-5}" reply <&5 || die "the input helper did not answer, see $sandbox/input.log"
  [ "$reply" = ok ] || die "$reply"
}

# The layout's bounding box, which absolute motion is a fraction of: a
# monitor turned a quarter (an odd transform) lies with its sides swapped.
layout_extent() {
  in_sandbox hyprctl monitors -j |
    jq -r 'map(if .transform % 2 == 1 then {x, y, width: .height, height: .width} else . end) | "\(map(.x + .width) | max) \(map(.y + .height) | max)"'
}

cmd_move() {
  [ $# -eq 2 ] || die "usage: $prog move X Y"
  input_cmd motion "$1" "$2" "$(layout_extent)"
}

# A left-button drag along X1 Y1 X2 Y2 ... (layout coordinates) at HZ
# motion events a second (default 240), timed by the helper itself.
cmd_drag() {
  local hz=240
  if [ "${1:-}" = --hz ]; then
    hz=$2
    shift 2
  fi
  [ $# -ge 4 ] && [ $(($# % 2)) -eq 0 ] || die "usage: $prog drag [--hz N] X1 Y1 X2 Y2 ..."
  input_timeout=$(($# / 2 / hz + 5)) input_cmd drag "$hz" "$(layout_extent)" "$@"
}
