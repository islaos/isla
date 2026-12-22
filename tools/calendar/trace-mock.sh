#!/usr/bin/env bash
# Plays a calendar mock scene in live mode and records the island's and the bubbles' shapes on every animation frame as JSON lines.
#
# Usage: tools/calendar/trace-mock.sh SCENE [MS] [OUT]
#   Records MS ms after the scene starts (default: its "mock SCENE MS" line in motions.steps, else 6000). OUT defaults to
#   /tmp/calendar-compare/traces/mock-SCENE.jsonl. One line per frame, the fields of trace-shell.sh's
#   lines: ms (since the scene started), gesture (false), key (the pager's glance), openView (the
#   stage's open state), w, h, r (the island's springs) and bubbles ([{ kind "bubble", key
#   "calendar", side, x, y, w, h, r }]: the bubble's springs, x and y its body in monitor px).
# The mock is served at MOCK_URL (default http://127.0.0.1:8791/calendar-final/index.html; when
# nothing answers there, this starts `python3 -m http.server 8791` over ~/isla-mocks and
# stops it after). Driven only with the agent-browser CLI in its own session
# (AGENT_BROWSER_SESSION, default calendar-trace; a fresh browser, never a personal profile).
set -euo pipefail

scene=${1:?usage: trace-mock.sh SCENE [MS] [OUT]}
here=$(cd "$(dirname "$0")" && pwd)
ms=${2:-$(awk -v s="$scene" '$1 == "mock" && $2 == s { print $3 }' "$here/motions.steps")}
ms=${ms:-6000}
out=${3:-/tmp/calendar-compare/traces/mock-$scene.jsonl}
url=${MOCK_URL:-http://127.0.0.1:8791/calendar-final/index.html}
export AGENT_BROWSER_SESSION=${AGENT_BROWSER_SESSION:-calendar-trace}
ab() { agent-browser "$@"; }
up() { python3 -c "import urllib.request as u, sys; u.urlopen(sys.argv[1])" "$url" 2>/dev/null; }

mkdir -p "$(dirname "$out")"
server=""
if ! up; then
  python3 -m http.server 8791 --bind 127.0.0.1 --directory "$HOME/isla-mocks" >/dev/null 2>&1 &
  server=$!
  for _ in $(seq 50); do
    if up; then break; fi
    sleep 0.1
  done
fi
trap '[ -z "$server" ] || kill "$server" 2>/dev/null; ab close >/dev/null 2>&1 || true' EXIT

# From the next hash change on, samples the first stage's island springs
# and its bubbles on every frame, in monitor px (the viewer scales the
# 2560 px monitor to fit).
read -r -d '' sampler <<'JS' || true
(() => {
  window.__tr = [];
  window.__t0 = null;
  window.addEventListener('hashchange', () => ((window.__t0 = performance.now()), (window.__tr = [])));
  const tick = () => {
    const s = Cal.Stage.all[0];
    if (window.__t0 !== null && s) {
      const mon = s.mon.getBoundingClientRect();
      const k = mon.width / (s.opts.w || 2560) || 1;
      const bubbles = s.bubbles.map((b) => {
        const r = b.island.root.getBoundingClientRect();
        return { kind: 'bubble', key: 'calendar', side: b.side, x: (r.left - mon.left) / k, y: (r.top - mon.top) / k,
          w: b.island.w.value, h: b.island.h.value, r: b.island.r.value, open: b.openName || '' };
      });
      const item = s.pager.items[s.pager.index];
      window.__tr.push({
        ms: Math.round(performance.now() - window.__t0), gesture: false, key: item ? item.id : '',
        openView: s.isOpen ? s.state : '', w: s.island.w.value, h: s.island.h.value, r: s.island.r.value, bubbles,
      });
    }
    requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
  return 'ok';
})()
JS

# A previous run's close may still be shutting its daemon down: retry the first command.
for try in $(seq 20); do
  ab set viewport 2400 1000 >/dev/null 2>&1 && break
  [ "$try" = 20 ] && ab set viewport 2400 1000
  sleep 0.5
done
ab open "$url#glance-next" >/dev/null
ab wait 'html[data-ready]' >/dev/null
ab eval "$sampler" >/dev/null
known=$(ab eval "Cal.Viewer.scenes.some((x) => x.id === '$scene')")
[ "$known" = true ] || {
  echo "trace-mock: no scene $scene" >&2
  exit 1
}
ab eval "location.hash = '$scene'" >/dev/null
sleep "$(awk -v ms="$ms" 'BEGIN { printf "%.3f", ms / 1000 }')"
ab eval 'JSON.stringify(window.__tr)' | python3 -c '
import json, sys
v = json.loads(sys.stdin.read())
v = json.loads(v) if isinstance(v, str) else v
with open(sys.argv[1], "w") as f:
    f.writelines(json.dumps(x) + "\n" for x in v)
print(sys.argv[1], len(v), "frames")
' "$out"
