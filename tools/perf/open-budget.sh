#!/usr/bin/env bash
# Measures how busy a sandbox island's GUI thread is while apps open and close, and while it idles.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/open-budget.sh [ROUNDS] [APP...]
#   APP is a pair of `isla` IPC calls, open:close (default: Slack, WhatsApp,
#   Spotify, Files, the launcher). Each round opens every app on DP-2 and
#   closes it, while perf samples the GUI thread at 999 Hz for 2.5 s; the
#   share of that window it was on a CPU is its load. Then 5 s with nothing
#   happening give the idle load. Prints one line per app (mean over the
#   rounds), the mean of all, and the idle load:
#     slack 19%  ...  mean 18.7%  idle 0%
# Compare two builds in the same sandbox, one right after the other: the
# numbers move with the host's load and CPU power profile. Needs perf:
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
sb() { isla-sandbox -s "$sandbox" "$@"; }

# The sandbox's Quickshell: the process whose environment names the sandbox.
pid=
for p in $(pgrep -f '/bin/\.?quickshell(-wrapped)? '); do
  if tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -q "$sandbox"; then
    pid=$p
    break
  fi
done
[ -n "$pid" ] || {
  echo "open-budget: no Quickshell in $sandbox" >&2
  exit 2
}

# Share of `secs` the GUI thread spent on a CPU while `cmd` ran.
busy() {
  local secs=$1 data
  shift
  data=$(mktemp)
  "$perf" record -q -F 999 -t "$pid" -o "$data" -- sleep "$secs" >/dev/null 2>&1 &
  local rec=$!
  sleep 0.3
  "$@"
  wait "$rec"
  echo $(($("$perf" script -i "$data" -F time 2>/dev/null | wc -l) * 100 / (999 * ${secs%.*})))
  rm -f "$data"
}

sb hyprctl dispatch focusmonitor DP-2 >/dev/null
declare -A sum=()
for _ in $(seq "$rounds"); do
  for app in "${apps[@]}"; do
    open=${app%%:*} close=${app##*:}
    load=$(busy 2.5 sb qs ipc call isla "$open")
    sb qs ipc call isla "$close" >/dev/null
    sleep 1.5
    sum[$open]=$((${sum[$open]:-0} + load))
  done
done
total=0
for app in "${apps[@]}"; do
  open=${app%%:*}
  mean=$((sum[$open] / rounds))
  total=$((total + mean))
  printf '%s %d%%  ' "${open#open}" "$mean"
done
idle=$(busy 5 true)
printf 'mean %d%%  idle %d%%\n' $((total / ${#apps[@]})) "$idle"
