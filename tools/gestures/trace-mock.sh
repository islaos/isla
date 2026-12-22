#!/usr/bin/env bash
# Plays a scene of the gestures mock in live mode and records the island's shape on every animation frame as JSON lines.
#
# Usage: tools/gestures/trace-mock.sh SCENE [OUT]
#   OUT defaults to /tmp/gestures-compare/traces/mock-SCENE.jsonl. One line per frame, the fields of
#   trace-shell.sh's lines: ms (since the scene started), gesture (the scene's pointer is pressed),
#   key, openView, w, h, r (the island's springs) and bubbles ([{ kind bubble|ear, key, side, x, y, w,
#   h, r, ... }] in DP-2 monitor px; a bubble's r is its bottom radius times its drawn scale, as the
#   shell's trace() gives it).
# Serves ~/isla-mocks read-only with the mock's tools/serve.py on MOCK_PORT (default 8823)
# and drives it only with the agent-browser CLI in its own session (AGENT_BROWSER_SESSION, default
# gestures-verify-trace; a fresh browser, never a personal profile). It opens index.html#rest, installs
# the sampler, switches the hash to SCENE (the page rebuilds and plays it) and records for the sum of
# the scene's step delays plus TRACE_TAIL ms (default 2500).
set -euo pipefail

scene=${1:?usage: trace-mock.sh SCENE [OUT]}
out=${2:-/tmp/gestures-compare/traces/mock-$scene.jsonl}
mock=$HOME/isla-mocks/gestures-final
port=${MOCK_PORT:-8823}
tail_ms=${TRACE_TAIL:-2500}
export AGENT_BROWSER_SESSION=${AGENT_BROWSER_SESSION:-gestures-verify-trace}
ab() { agent-browser "$@"; }

mkdir -p "$(dirname "$out")"
(cd "$mock" && exec python3 tools/serve.py "$port") &
server=$!
trap 'kill "$server" 2>/dev/null; ab close >/dev/null 2>&1 || true' EXIT
for _ in $(seq 50); do
  python3 -c "import urllib.request as u; u.urlopen('http://127.0.0.1:$port/gestures-final/index.html')" 2>/dev/null && break
  sleep 0.1
done

# Samples DP-2's island (springs) and its bubbles and ears (rects of their
# bodies, in monitor px) on every frame from the next hash change on. A
# bubble or ear the engine has not painted yet (no transform) is left out:
# its body still sits at the stage's corner.
read -r -d '' sampler <<'JS' || true
(() => {
  const F = window.Final;
  window.__tr = [];
  window.__t0 = null;
  window.addEventListener('hashchange', () => ((window.__t0 = performance.now()), (window.__tr = [])));
  const rect = (el) => {
    const mon = document.querySelector('.f-mon').getBoundingClientRect();
    const k = mon.width / (document.querySelector('.f-stage.is-dual') ? 800 : 1600) || 1;
    const off = document.querySelector('.f-stage.is-dual') ? 880 : 480;
    const r = el.getBoundingClientRect();
    return { x: (r.left - mon.left) / k + off, y: (r.top - mon.top) / k, w: r.width / k, h: r.height / k };
  };
  const tick = () => {
    const s = F.shells && F.shells[0];
    if (window.__t0 !== null && s) {
      const painted = (x) => x.el.style.transform !== '';
      const bubbles = s.bubbles.list.filter(painted).map((b) => {
        const box = rect(b.body);
        const r = b.br.value * (b.w ? box.w / b.w : 1);
        return Object.assign({ kind: 'bubble', key: b.id, side: b.side, r, s: b.s.value, vis: b.vis.value, tether: b.tether.value }, box);
      });
      for (const e of s.bubbles.ears.filter(painted))
        bubbles.push(Object.assign({ kind: 'ear', key: e.ev.n ? e.ev.n.id : e.ev.kind, side: e.side, o: e.o.value, ink: e.ink.value, tether: e.tether.value }, rect(e.body)));
      window.__tr.push({
        ms: Math.round(performance.now() - window.__t0), gesture: !!document.querySelector('.f-cursor.is-down'),
        key: s.current ? s.current.id : '', openView: s.openView || '',
        w: s.island.w.value, h: s.island.h.value, r: s.island.r.value, bubbles,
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
ab open "http://127.0.0.1:$port/gestures-final/index.html#rest" >/dev/null
ab wait '[data-ready]' >/dev/null
ab eval "$sampler" >/dev/null
total=$(ab eval "(() => { const s = Final.scenes.find((x) => x.id === '$scene'); return s ? s.steps.reduce((a, st) => a + st[0], 0) : -1; })()")
[ "$total" -ge 0 ] || {
  echo "trace-mock: no scene $scene" >&2
  exit 1
}
ab eval "location.hash = '$scene'" >/dev/null
sleep "$(awk -v ms="$((total + tail_ms))" 'BEGIN { printf "%.3f", ms / 1000 }')"
ab eval 'JSON.stringify(window.__tr)' | python3 -c '
import json, sys
v = json.loads(sys.stdin.read())
v = json.loads(v) if isinstance(v, str) else v
with open(sys.argv[1], "w") as f:
    f.writelines(json.dumps(x) + "\n" for x in v)
print(sys.argv[1], len(v), "frames")
' "$out"
