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
  read -r -t 5 reply <&5 || die "the input helper did not answer, see $sandbox/input.log"
  [ "$reply" = ok ] || die "$reply"
}

cmd_move() {
  local extent
  [ $# -eq 2 ] || die "usage: $prog move X Y"
  # Absolute motion is a fraction of the layout's bounding box.
  extent=$(in_sandbox hyprctl monitors -j | jq -r '"\(map(.x + .width) | max) \(map(.y + .height) | max)"')
  input_cmd motion "$1" "$2" "$extent"
}
