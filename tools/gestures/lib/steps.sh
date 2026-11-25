# Isla gestures scene DSL: plays one step line against the sandbox; sourced by run-scenes.sh and trace-shell.sh.
# The step_* globals are read by the scripts that source this file.
# shellcheck shell=bash disable=SC2034
#
# Steps (one per line; a line starting with "#" is a comment; quotes group words, nothing expands):
#   ipc TARGET FN [ARGS]     qs ipc call TARGET FN ARGS (e.g. ipc isla glanceNext)
#   glance KEY               jump DP-2's pager to carousel KEY (isla glanceJump N)
#   notify ARGS              notify-send ARGS on the sandbox bus
#   hypr DISPATCH [ARGS]     hyprctl dispatch (e.g. hypr workspace 3, hypr focusmonitor DP-4, or a Lua hl.dsp.* expr)
#   hyprkw LUA               hyprctl eval (e.g. hyprkw 'hl.workspace_rule({ workspace = "4", monitor = "DP-2", persistent = true })')
#   move P                   pointer to point P; click [BTN], press [BTN], release [BTN]
#   drag P0 P1 MS            press at P0, glide to P1 over MS (eased, ~60 moves/s), release
#   draghold P0 P1 MS        the same without the release (frames in the middle of a gesture)
#   scroll N, key COMBO, type TEXT, hold MODS    the sandbox input helper
#   wait MS                  sleep
#   shot                     DP-2 "480,0 1600x800" to $step_out/shell-$step_id.png (run-scenes.sh shoots at the end when a scene has none)
#   twomon                   DP-2 "880,0 800x800" and DP-4 "560,0 800x800" side by side, same file
#   expect-unsupported WHY   mark the scene unsupported (the lines after it still run)
# Points: "X,Y" (layout px; also "X Y" for move and "X0 Y0 X1 Y1 MS" for drags),
# "@part" or "@part/DX,DY" with parts from lib/part_point.py (pill, bubble:KEY, ear, qa:N).

steps_dir=$(dirname "${BASH_SOURCE[0]}")
sb=("${ISLA_SANDBOX_BIN:-isla-sandbox}")
step_out=/tmp/gestures-compare/shell
step_id=""
step_errors=()
step_unsupported=""
step_pressed=""

sbx() { "${sb[@]}" "$@"; }

step_fail() {
  step_errors+=("$*")
  echo "  ! $*" >&2
}

# A fresh scene: its shot goes to OUT/shell-ID.png.
step_begin() {
  step_id=$1 step_out=$2 step_unsupported=""
  step_errors=()
}

deck_json() { sbx qs ipc call isladev deckState "${1:-DP-2}" 2>/dev/null; }

# "X Y" of a point token.
step_point() {
  local tok=$1 part=${1#@} off dx=0 dy=0
  if [[ $tok =~ ^(-?[0-9]+),(-?[0-9]+)$ ]]; then
    echo "${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"
    return
  fi
  [[ $tok == @* ]] || return 1
  if [[ $part == */* ]]; then
    off=${part#*/} part=${part%%/*}
    dx=${off%,*} dy=${off#*,}
  fi
  deck_json DP-2 | python3 "$steps_dir/part_point.py" "$part" "$dx" "$dy"
}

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

step_shot() {
  local file="$step_out/shell-$step_id.png" tmp
  mkdir -p "$step_out"
  if [ "$1" = twomon ]; then
    tmp=$(mktemp -d)
    if ! sbx shot DP-2 "880,0 800x800" "$tmp/a.png" || ! sbx shot DP-4 "560,0 800x800" "$tmp/b.png" ||
      ! magick "$tmp/a.png" "$tmp/b.png" +append "$file"; then
      step_fail "twomon failed"
    fi
    rm -rf "$tmp"
    return
  fi
  sbx shot DP-2 "480,0 1600x800" "$file" || step_fail "shot failed"
}

# glance KEY: the 1-based position of KEY in DP-2's carousel, then the jump.
step_glance() {
  local n
  n=$(deck_json DP-2 | python3 -c 'import json,sys; k=json.load(sys.stdin).get("keys",[]); print(k.index(sys.argv[1])+1 if sys.argv[1] in k else "")' "$1")
  [ -n "$n" ] || {
    step_fail "glance: no $1 in the carousel"
    return
  }
  sbx qs ipc call isla glanceJump "$n" >/dev/null || step_fail "glance $1"
}

step_move() {
  local at
  if [ $# -eq 2 ]; then at="$1 $2"; else at=$(step_point "$1") || {
    step_fail "move: cannot resolve $1"
    return
  }; fi
  # shellcheck disable=SC2086
  sbx move $at || step_fail "move $at"
}

# Plays one line.
step_run() {
  local line=$1 out
  local -a w
  [[ $line =~ ^[[:space:]]*(#|$) ]] && return 0
  mapfile -t w < <(xargs printf '%s\n' <<<"$line")
  case ${w[0]} in
  ipc)
    # qs answers 0 even for a missing target or function; its messages tell.
    if ! out=$(sbx qs ipc call "${w[@]:1}" 2>&1) || [[ $out =~ (not found|arguments provided|^Error) ]]; then
      step_fail "ipc ${w[*]:1}: ${out//$'\n'/ }"
    elif [ -n "$out" ]; then
      echo "    $out" >&2
    fi
    ;;
  glance) step_glance "${w[1]}" ;;
  notify) sbx notify "${w[@]:1}" || step_fail "notify" ;;
  hypr)
    case "${w[1]:-}" in
    workspace) sbx hyprctl dispatch "hl.dsp.focus({ workspace = \"${w[2]}\" })" >/dev/null || step_fail "hypr ${w[*]:1}" ;;
    focusmonitor) sbx hyprctl dispatch "hl.dsp.focus({ monitor = \"${w[2]}\" })" >/dev/null || step_fail "hypr ${w[*]:1}" ;;
    *) sbx hyprctl dispatch "${w[*]:1}" >/dev/null || step_fail "hypr ${w[*]:1}" ;;
    esac
    ;;
  hyprkw) sbx hyprctl eval "${w[*]:1}" >/dev/null || step_fail "hyprkw ${w[*]:1}" ;;
  move) step_move "${w[@]:1}" ;;
  click | scroll | key | type | hold) sbx "${w[@]}" || step_fail "${w[*]}" ;;
  press)
    if sbx press "${w[@]:1}"; then step_pressed=${w[1]:-left}; else step_fail "press"; fi
    ;;
  release)
    if sbx release "${w[@]:1}"; then step_pressed=""; else step_fail "release"; fi
    ;;
  drag | draghold)
    if [ ${#w[@]} -eq 6 ]; then w=("${w[0]}" "${w[1]},${w[2]}" "${w[3]},${w[4]}" "${w[5]}"); fi
    step_drag "${w[1]}" "${w[2]}" "${w[3]}" "$([ "${w[0]}" = draghold ] && echo hold)"
    ;;
  wait) sleep "$(awk -v ms="${w[1]}" 'BEGIN { printf "%.3f", ms / 1000 }')" ;;
  shot | twomon) step_shot "${w[0]}" ;;
  expect-unsupported) step_unsupported=${w[*]:1} ;;
  *) step_fail "unknown step: $line" ;;
  esac
}

# Lets go of whatever a scene left pressed or held.
step_release_all() {
  if [ -n "$step_pressed" ]; then
    sbx release "$step_pressed" || true
    step_pressed=""
  fi
  sbx hold none >/dev/null 2>&1 || true
}
