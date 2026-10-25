#!/usr/bin/env bash
# Starts the player N times in a row through the headless client and counts the starts that delivered frames (the start hang's proof).
#
# soak.sh HEADLESS PLAYER VIDEO COUNT LOG [CLIENT ARGS...]
# Every run's summary line goes to LOG; the last line printed is the total.
# A run that delivers no frame within the client's --timeout is a hang.
set -euo pipefail

headless=${1:?usage: soak.sh HEADLESS PLAYER VIDEO COUNT LOG [CLIENT ARGS...]}
player=${2:?} video=${3:?} count=${4:?} log=${5:?}
shift 5

: >"$log"
ok=0
for i in $(seq "$count"); do
  line=$("$headless" "$@" "$player" "$video" 2>>"$log.stderr" || true)
  echo "run $i: $line" >>"$log"
  case "$line" in "headless: ok"*) ok=$((ok + 1)) ;; esac
done
echo "soak: $ok of $count starts delivered frames ($*)" | tee -a "$log"
[ "$ok" -eq "$count" ]
