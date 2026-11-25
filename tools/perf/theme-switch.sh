#!/usr/bin/env bash
# Measures how much work a sandbox island's GUI thread does while the appearance flips between light and dark.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/theme-switch.sh [FLIPS] [VIEW...]
#   VIEW is a monitor and a pair of `isla` IPC calls, MONITOR:open:close,
#   each call `fn` or `fn=arg` (DP-4:openControl=sound:toggleControl)
#   (default: the hub on DP-2, the Control center on DP-4). Every view
#   opens on its monitor first, so the fade repaints open views on both;
#   then the appearance flips FLIPS times (default 6), light to dark and
#   back, while `perf stat` watches the GUI thread for 1 s around each flip;
#   then 5 s with nothing happening give the idle cost, and the views
#   close. Prints, per flip, the share of the window the thread was on a
#   CPU and the user-space instructions it retired, then their means and
#   the idle pair:
#     dark 9% 210M  light 8% 205M  ...  mean 8% 207M  idle 0% 2M
# The instruction count is the steadier number (see open-budget.sh). It
# leaves the appearance on the last flip's mode. Needs perf:
#   PERF=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#perf)/bin/perf
set -uo pipefail

sandbox=${ISLA_SANDBOX:?set ISLA_SANDBOX (isla-sandbox start prints it)}
flips=${1:-6}
shift || true
views=("$@")
[ ${#views[@]} -gt 0 ] || views=(DP-2:toggleHome:toggleHome DP-4:toggleControl:toggleControl)
perf=${PERF:-perf}
command -v "$perf" >/dev/null || {
  echo "theme-switch: no perf; set PERF (see the header)" >&2
  exit 2
}
sb() { ${ISLA_SANDBOX_BIN:-isla-sandbox} -s "$sandbox" "$@"; }
# One `isla` IPC call, `fn` or `fn=arg`.
isla() { if [[ $1 == *=* ]]; then sb qs ipc call isla "${1%%=*}" "${1#*=}"; else sb qs ipc call isla "$1"; fi; }
# Runs a view's call (field 2 opens, 3 closes) with its monitor focused.
view() {
  local monitor=${1%%:*} calls=${1#*:}
  sb hyprctl dispatch "hl.dsp.focus({ monitor = \"$monitor\" })" >/dev/null
  if [ "$2" = open ]; then isla "${calls%%:*}"; else isla "${calls#*:}"; fi >/dev/null
  sleep 1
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
  echo "theme-switch: no Quickshell in $sandbox" >&2
  exit 2
}

# The same process as the sandbox's pid namespace numbers it (the last
# NSpid field): perf counts a task only from inside its user namespace
# (the sandbox's own, see docs/sandbox.md), so it runs there with that pid.
inner=$(awk '/^NSpid:/ { print $NF }' "/proc/$pid/status")
[ -n "$inner" ] || {
  echo "theme-switch: no namespace pid for $pid" >&2
  exit 2
}

# CPU time of the GUI thread in clock ticks, user and system, from /proc.
ticks() {
  awk '{ sub(/.*\) /, ""); print $12 + $13 }' "/proc/$pid/task/$pid/stat"
}

# "<busy %> <millions of instructions>" of the GUI thread over `secs` while
# `cmd` runs. Hybrid CPUs report instructions once per core type: summed.
# The busy share comes from /proc: perf's task-clock counts only user time
# under the default perf_event_paranoid.
work() {
  local secs=$1 out t0 t1
  shift
  out=$(mktemp)
  t0=$(ticks)
  sb run "$perf" stat -x, -e instructions:u -t "$inner" -o "$out" -- sleep "$secs" &
  local stat=$!
  sleep 0.3
  "$@" >/dev/null
  wait "$stat"
  t1=$(ticks)
  awk -F, -v secs="$secs" -v ticks=$((t1 - t0)) -v hz="$(getconf CLK_TCK)" '
    $3 ~ /instructions/ { ins += $1 }
    END { printf "%d %d\n", ticks * 100 / (hz * secs), ins / 1e6 }' "$out"
  rm -f "$out"
}

for v in "${views[@]}"; do view "$v" open; done
# Start from light, settled, so the first measured flip goes to dark.
isla appearance=light >/dev/null
sleep 1
tb=0 ti=0 mode=light
for _ in $(seq "$flips"); do
  if [ "$mode" = light ]; then mode=dark; else mode=light; fi
  read -r b i < <(work 1 isla "appearance=$mode")
  tb=$((tb + b)) ti=$((ti + i))
  printf '%s %d%% %dM  ' "$mode" "$b" "$i"
done
read -r ib ii < <(work 5 true)
printf 'mean %d%% %dM  idle %d%% %dM\n' $((tb / flips)) $((ti / flips)) "$ib" "$ii"
for v in "${views[@]}"; do view "$v" close; done
