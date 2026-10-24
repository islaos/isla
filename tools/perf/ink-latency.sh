#!/usr/bin/env bash
# Measures Annotate's pointer to pixel latency in the sandbox: strokes drawn at a mouse's report rate, each event timed from its arrival and from the compositor's event time to the swap of the frame that drew it.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/ink-latency.sh [STROKES] [HZ] [POINTS]
#   Opens Annotate on MONITOR (default DP-2, focused first), draws STROKES
#   (default 6) pen strokes of POINTS points each (default 480, 2 s at
#   240 Hz; 2400 is a 10 s scribble), loops travelling across the
#   monitor, at HZ motion events a second (default 240), and prints the
#   latency figures (isladevannotate, InkLatency) in ms:
#     240 Hz, 2880 events, 2874 frames: arrival median 3.1 p95 4.4 max 7.9; event median 4.0 p95 5.0 max 9.0
#   `arrival` starts when the event reaches the drawing, `event` at the
#   wl_pointer time (CLOCK_MONOTONIC ms), so it includes the delivery.
#   Both end at the swap: the compositor shows that buffer at its next
#   refresh. Needs a sandbox started with ISLA_DEV=1 and Isla.Ink on its
#   QML_IMPORT_PATH (docs/sandbox.md, "Annotate").
set -euo pipefail

sandbox=${ISLA_SANDBOX:?set ISLA_SANDBOX (isla-sandbox start prints it)}
strokes=${1:-6}
hz=${2:-240}
count=${3:-480}
monitor=${MONITOR:-DP-2}
sb() { ${ISLA_SANDBOX_BIN:-isla-sandbox} -s "$sandbox" "$@"; }

read -r mx my mw mh < <(sb hyprctl -j monitors | jq -r --arg m "$monitor" '.[] | select(.name == $m) | "\(.x) \(.y) \(.width) \(.height)"')
[ -n "${mw:-}" ] || {
  echo "ink-latency: no monitor $monitor" >&2
  exit 2
}
sb move $((mx + mw / 2)) $((my + mh / 2))
sb qs ipc call isla-annotate open
for _ in $(seq 50); do
  sb qs ipc call isla-annotate status | grep -q '"phase":"drawing"' && break
  sleep 0.1
done
sb qs ipc call isladevannotate measure true
sb qs ipc call isladevannotate latency >/dev/null

# Loops 50 px across travelling over the middle of the monitor, one
# stroke per row, clear of the toolbar at the top: every event moves the
# pointer about 6 px, so none is dropped as too close to the last.
for s in $(seq "$strokes"); do
  points=$(awk -v n="$count" -v x0=$((mx + mw / 8)) -v w=$((mw * 3 / 4)) -v y0=$((my + 160 + s * (mh - 320) / (strokes + 1))) \
    'BEGIN { for (i = 0; i < n; i++) printf "%d %d ", x0 + w * i / (n - 1) + 50 * cos(i / 8), y0 + 50 * sin(i / 8) }')
  # shellcheck disable=SC2086
  sb drag --hz "$hz" $points
done

json=$(sb qs ipc call isladevannotate latency)
sb qs ipc call isladevannotate measure false
sb qs ipc call isla-annotate cancel
jq -r --arg hz "$hz" '"\($hz) Hz, \(.arrivalCount) events, \(.frames) frames: arrival median \(.arrivalMedian * 10 | round / 10) p95 \(.arrivalP95 * 10 | round / 10) max \(.arrivalMax * 10 | round / 10); event median \(.eventMedian // "n/a") p95 \(.eventP95 // "n/a") max \(.eventMax // "n/a")"' <<<"$json"
