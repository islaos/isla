#!/usr/bin/env bash
# Measures the frame rate a sandbox island actually achieves, and its GUI thread's busy share, while its motions play (the hub opening, a glance paging).
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/frame-rate.sh [ROUNDS] [ACTION...]
#   ACTION is a pair of IPC calls, there:back, each `fn` or `fn=arg` on
#   the `isla` target (openControl=network:toggleControl), or
#   `target.fn[=arg]` on another (isladevbt.pair=K380:isladevbt.answer=0),
#   or an `isla-sandbox fake` command (fake polkit begin ACTION) (default
#   toggleHome:toggleHome, the hub opening and closing, and
#   glanceNext:glancePrev, a page to the next glance and back; a running
#   timer gives the carousel that second glance). Each call is measured on
#   its own: the island of MONITOR (default DP-2, focused first) records
#   its frames for 1.5 s from the call, or WINDOW's (switcher@DP-2,
#   overview@DP-2: the window switcher's or the workspace overview's
#   overlay, while it is mapped). Needs a sandbox started with
#   ISLA_DEV=1 (isladevframes, isladevtimer). Prints per call, over the
#   rounds:
#     toggleHome 236 fps, worst 9 ms, late 1.0, busy 31%  ...
#   fps is frames per second over the motion: from the first run of five
#   gaps of 50 ms or less to the last such run. Gaps outside it are rest,
#   not motion. The first is mostly the IPC call's own latency, so a stall
#   right at the start hides there. So are the lone frames an island at rest
#   draws for a ticking text (a timer's ring every 200 ms, a clock each
#   second): two such sources can land frames a few ms apart, and a trim at
#   the first short gap would count the 200 ms of rest between them as a
#   stall. worst is the longest gap between two frames inside the motion,
#   stalls included, late the frames per run that came over 1.5 frame times
#   after the one before, and busy the share of the wall time between the
#   call and the end of recording that the GUI thread spent on a CPU.
#   Compare two versions in the same mode and at the same refresh rate, one
#   right after the other (docs/sandbox.md, "Slow CPU mode").
set -uo pipefail

sandbox=${ISLA_SANDBOX:?set ISLA_SANDBOX (isla-sandbox start prints it)}
rounds=${1:-3}
shift || true
actions=("$@")
[ ${#actions[@]} -gt 0 ] || actions=(toggleHome:toggleHome glanceNext:glancePrev)
monitor=${MONITOR:-DP-2}
sb() { ${ISLA_SANDBOX_BIN:-isla-sandbox} -s "$sandbox" "$@"; }
# One IPC call: `fn` or `fn=arg` on `isla`, `target.fn[=arg]` on another;
# or `fake ...`, an isla-sandbox fake command (`fake polkit begin ACTION`).
isla() {
  if [[ $1 == "fake "* ]]; then
    local words
    read -ra words <<<"$1"
    sb "${words[@]}"
    return
  fi
  local target=isla fn=${1%%=*}
  [[ $fn == *.* ]] && target=${fn%%.*} fn=${fn#*.}
  if [[ $1 == *=* ]]; then sb qs ipc call "$target" "$fn" "${1#*=}"; else sb qs ipc call "$target" "$fn"; fi
}

# The sandbox's Quickshell: the process whose environment names the sandbox.
pid=
for p in $(pgrep -f '/bin/\.?quickshell(-wrapped)? '); do
  if tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qx "ISLA_SANDBOX_OWNED=$sandbox"; then
    pid=$p
    break
  fi
done
[ -n "$pid" ] || {
  echo "frame-rate: no Quickshell in $sandbox" >&2
  exit 2
}
if ! sb qs ipc show 2>/dev/null | grep -q isladevframes; then
  echo "frame-rate: no isladevframes target; start the sandbox with ISLA_DEV=1" >&2
  exit 2
fi
hz=$(sb hyprctl -j monitors | jq -r --arg m "$monitor" '.[] | select(.name == $m) | .refreshRate')
[ -n "$hz" ] || {
  echo "frame-rate: no monitor $monitor" >&2
  exit 2
}

# CPU time of the GUI thread in clock ticks, user and system, from /proc.
ticks() {
  awk '{ sub(/.*\) /, ""); print $12 + $13 }' "/proc/$pid/task/$pid/stat"
}

# "<frames> <ms of motion> <worst gap ms> <late frames> <busy %>" for one call.
measure() {
  local t0 t1 w0 w1 gaps
  sb qs ipc call isladevframes start "${WINDOW:-$monitor}" >/dev/null
  w0=$(date +%s%N) t0=$(ticks)
  isla "$1" >/dev/null
  sleep 1.5
  t1=$(ticks) w1=$(date +%s%N)
  gaps=$(sb qs ipc call isladevframes stop)
  awk -v hz="$hz" -v ticks=$((t1 - t0)) -v clk="$(getconf CLK_TCK)" -v wall_ms=$(((w1 - w0) / 1000000)) '
    # The motion: from the first run of `run` gaps of 50 ms or less to
    # the last one; lone rest frames never make such a run.
    function short(i, j) { if (i < 1) return 0; for (j = i; j < i + run; j++) if (j > NF || $j > 50) return 0; return 1 }
    { run = 5; a = 1; b = NF
      while (a <= NF && !short(a)) a++
      while (b >= a && !short(b - run + 1)) b--
      for (i = a; i <= b; i++) { g = $i; n++; span += g
        if (g > worst) worst = g; if (g > 1500 / hz) late++ } }
    END { printf "%d %d %d %d %d\n", n, span, worst, late, ticks * 100000 / (clk * wall_ms) }' <<<"$gaps"
}

sb hyprctl dispatch "hl.dsp.focus({ monitor = \"$monitor\" })" >/dev/null
if [[ " ${actions[*]} " == *glance* ]]; then
  sb qs ipc call isladevtimer start 3600 Perf >/dev/null
  sleep 1
fi
# Keys "CALL" and "CALL (back)", in the order they run.
declare -A frames=() span=() worst=() late=() busy=()
calls=()
for app in "${actions[@]}"; do
  calls+=("${app%%:*}" "${app##*:} (back)")
done
for _ in $(seq "$rounds"); do
  for key in "${calls[@]}"; do
    read -r f s w l b < <(measure "${key% (back)}")
    frames[$key]=$((${frames[$key]:-0} + f)) span[$key]=$((${span[$key]:-0} + s))
    late[$key]=$((${late[$key]:-0} + l)) busy[$key]=$((${busy[$key]:-0} + b))
    [ "$w" -le "${worst[$key]:-0}" ] || worst[$key]=$w
    sleep 0.5
  done
done
for key in "${calls[@]}"; do
  awk -v k="$key" -v f="${frames[$key]}" -v s="${span[$key]}" -v w="${worst[$key]:-0}" \
    -v l="${late[$key]}" -v b="${busy[$key]}" -v r="$rounds" \
    'BEGIN { printf "%s %d fps, worst %d ms, late %.1f, busy %d%%  ", k, s ? f * 1000 / s : 0, w, l / r, b / r }'
done
echo
if [[ " ${actions[*]} " == *glance* ]]; then
  sb qs ipc call isladevtimer idle >/dev/null
fi
