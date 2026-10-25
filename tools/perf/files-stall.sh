#!/usr/bin/env bash
# Measures the GUI thread's longest stall while Isla Files goes to a big folder in a sandbox.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/files-stall.sh FOLDER [ROUNDS]
#   Needs a sandbox started with ISLA_DEV=1 (isladevstall). Each round
#   opens Files on FOLDER's parent, then records the GUI thread's stalls
#   (a 1 ms timer's late ticks) while it goes to FOLDER, for 3 s:
#     open 1: max 27 over 27 6
#   max is the longest gap in ms, over every gap over 4 ms (one frame at
#   240 Hz). FOLDER is any folder the sandbox reads, say 10,000 empty
#   files made with `touch`; its parent should be small.
set -uo pipefail

sandbox=${ISLA_SANDBOX:?set ISLA_SANDBOX (isla-sandbox start prints it)}
folder=${1:?usage: files-stall.sh FOLDER [ROUNDS]}
rounds=${2:-3}
sb() { ${ISLA_SANDBOX_BIN:-isla-sandbox} -s "$sandbox" "$@"; }

for round in $(seq 1 "$rounds"); do
  sb qs ipc call isla openFilesAt "$(dirname "$folder")" >/dev/null
  sleep 2
  sb qs ipc call isladevstall start >/dev/null
  sb qs ipc call isla openFilesAt "$folder" >/dev/null
  sleep 3
  echo "open $round: $(sb qs ipc call isladevstall stop)"
  sb qs ipc call isla closeFiles >/dev/null
  sleep 1
done
