#!/usr/bin/env bash
# Measures the sandbox's lock screen: the frame rate of its lock-in and unlock motions, and its GUI thread's work while it sits locked and idle.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/lock/lock-perf.sh [ROUNDS]
#   With the session locked by the sandbox's isla-lock (started with
#   ISLA_DEV=1, tools/lock/sandbox-lock.sh). Each round plays the unlock
#   motion (isladevlock leave: the card shrinks into the pill, the lock
#   held) and the lock-in (come) on MONITOR (default DP-2), recording that
#   surface's frames for 1.5 s from the call, then the lock sits for 5 s
#   untouched. Prints, over the rounds:
#     unlock 59 fps, worst 18 ms, late 0.3, busy 12%  lock-in ...  idle 0% 1M
#   fps, worst, late and busy as tools/perf/frame-rate.sh counts them; idle
#   is the GUI thread's busy share and user-space instructions over the 5 s
#   (needs perf: PERF=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#perf)/bin/perf).
set -uo pipefail

sandbox=${ISLA_SANDBOX:?set ISLA_SANDBOX (isla-sandbox start prints it)}
rounds=${1:-3}
monitor=${MONITOR:-DP-2}
perf=${PERF:-perf}
here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
sb() { ${ISLA_SANDBOX_BIN:-isla-sandbox} -s "$sandbox" "$@"; }
lock() { sb run "$here/sandbox-lock.sh" ipc "$@"; }
command -v "$perf" >/dev/null || {
  echo "lock-perf: no perf; set PERF" >&2
  exit 2
}

# The lock screen's Quickshell: the sandbox's process running lock.qml.
pid=
for p in $(pgrep -f '/bin/\.?quickshell(-wrapped)? .*lock\.qml'); do
  if tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qx "ISLA_SANDBOX_OWNED=$sandbox"; then
    pid=$p
    break
  fi
done
[ -n "$pid" ] || {
  echo "lock-perf: no lock screen in $sandbox" >&2
  exit 2
}
hz=$(sb hyprctl -j monitors | jq -r --arg m "$monitor" '.[] | select(.name == $m) | .refreshRate')

ticks() {
  awk '{ sub(/.*\) /, ""); print $12 + $13 }' "/proc/$pid/task/$pid/stat"
}

# "<frames> <worst gap ms> <late frames> <busy %>" for one motion.
measure() {
  local t0 t1 w0 w1 gaps
  lock framesStart "$monitor" >/dev/null
  w0=$(date +%s%N) t0=$(ticks)
  lock "$1" >/dev/null
  sleep 1.5
  t1=$(ticks) w1=$(date +%s%N)
  gaps=$(lock framesStop)
  awk -v hz="$hz" -v ticks=$((t1 - t0)) -v clk="$(getconf CLK_TCK)" -v wall_ms=$(((w1 - w0) / 1000000)) '
    { a = 1; b = NF
      while (a <= b && $a > 50) a++
      while (b >= a && $b > 50) b--
      for (i = a; i <= b; i++) { g = $i; n++; span += g
        if (g > worst) worst = g; if (g > 1500 / hz) late++ } }
    END { printf "%d %d %d %d %d\n", n, span, worst, late, ticks * 100000 / (clk * wall_ms) }' <<<"$gaps"
}

# "<busy %> <millions of instructions>" of the GUI thread over 5 s idle.
idle() {
  local out t0 t1
  out=$(mktemp)
  t0=$(ticks)
  "$perf" stat -x, -e instructions:u -t "$pid" -o "$out" -- sleep 5
  t1=$(ticks)
  awk -F, -v ticks=$((t1 - t0)) -v hz="$(getconf CLK_TCK)" '
    $3 ~ /instructions/ { ins += $1 }
    END { printf "%d %d\n", ticks * 100 / (hz * 5), ins / 1e6 }' "$out"
  rm -f "$out"
}

declare -A frames=() span=() worst=() late=() busy=()
ib=0 ii=0
for _ in $(seq "$rounds"); do
  for motion in leave come; do
    read -r f s w l b < <(measure "$motion")
    frames[$motion]=$((${frames[$motion]:-0} + f)) span[$motion]=$((${span[$motion]:-0} + s))
    late[$motion]=$((${late[$motion]:-0} + l)) busy[$motion]=$((${busy[$motion]:-0} + b))
    [ "$w" -gt "${worst[$motion]:-0}" ] && worst[$motion]=$w
  done
  read -r b i < <(idle)
  ib=$((ib + b)) ii=$((ii + i))
done
for motion in leave come; do
  name=$([ "$motion" = leave ] && echo unlock || echo lock-in)
  awk -v n="$name" -v f="${frames[$motion]}" -v s="${span[$motion]}" -v w="${worst[$motion]:-0}" \
    -v l="${late[$motion]}" -v b="${busy[$motion]}" -v r="$rounds" \
    'BEGIN { printf "%s %d fps, worst %d ms, late %.1f, busy %d%%  ", n, (s > 0 ? f * 1000 / s : 0), w, l / r, b / r }'
done
printf 'idle %d%% %dM\n' $((ib / rounds)) $((ii / rounds))
