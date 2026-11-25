#!/usr/bin/env bash
# Measures how much work a sandbox island's GUI thread does while apps open and close, and while it idles.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/open-budget.sh [ROUNDS] [APP...]
#   APP is a pair of IPC calls, open:close, each `fn` or `fn=arg` on the
#   `isla` target (openControl=network:toggleControl), or `target.fn[=arg]`
#   on another (isladevbt.pair=K380:isladevbt.answer=0), or an
#   `isla-sandbox fake` command (fake polkit begin ACTION:isla-polkit.cancel)
#   (default: Slack, WhatsApp,
#   Spotify, Files, the launcher). Each round opens every app on DP-2 and
#   closes it while `perf stat` watches the GUI thread for 2.5 s; then 5 s
#   with nothing happening give the idle cost. Prints, per app (mean over
#   the rounds), the share of the window the thread was on a CPU and the
#   user-space instructions it retired, then their means and the idle pair:
#     Slack 19% 520M  ...  mean 18% 480M  idle 0% 3M
# The instruction count is the steadier number: it barely moves with the
# host's load, turbo or power profile, while the share does. Compare two
# versions in the same sandbox, one right after the other, at the desk's
# refresh rates. Needs perf:
#   PERF=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#perf)/bin/perf
set -uo pipefail

sandbox=${ISLA_SANDBOX:?set ISLA_SANDBOX (isla-sandbox start prints it)}
rounds=${1:-3}
shift || true
apps=("$@")
[ ${#apps[@]} -gt 0 ] || apps=(openSlack:closeSlack openWhatsApp:closeWhatsApp openSpotify:closeSpotify
  openFiles:closeFiles openLauncher:closeLauncher)
perf=${PERF:-perf}
command -v "$perf" >/dev/null || {
  echo "open-budget: no perf; set PERF (see the header)" >&2
  exit 2
}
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
  echo "open-budget: no Quickshell in $sandbox" >&2
  exit 2
}

# The same process as the sandbox's pid namespace numbers it (the last
# NSpid field): perf counts a task only from inside its user namespace
# (the sandbox's own, see docs/sandbox.md), so it runs there with that pid.
inner=$(awk '/^NSpid:/ { print $NF }' "/proc/$pid/status")
[ -n "$inner" ] || {
  echo "open-budget: no namespace pid for $pid" >&2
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

sb hyprctl dispatch 'hl.dsp.focus({ monitor = "DP-2" })' >/dev/null
declare -A busy=() ins=()
for _ in $(seq "$rounds"); do
  for app in "${apps[@]}"; do
    open=${app%%:*} close=${app##*:}
    read -r b i < <(work 2.5 isla "$open")
    isla "$close" >/dev/null
    sleep 1.5
    busy[$open]=$((${busy[$open]:-0} + b))
    ins[$open]=$((${ins[$open]:-0} + i))
  done
done
tb=0 ti=0
for app in "${apps[@]}"; do
  open=${app%%:*}
  b=$((busy[$open] / rounds)) i=$((ins[$open] / rounds))
  tb=$((tb + b)) ti=$((ti + i))
  printf '%s %d%% %dM  ' "${open#open}" "$b" "$i"
done
read -r ib ii < <(work 5 true)
printf 'mean %d%% %dM  idle %d%% %dM\n' $((tb / ${#apps[@]})) $((ti / ${#apps[@]})) "$ib" "$ii"
