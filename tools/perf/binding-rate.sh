#!/usr/bin/env bash
# Counts the QML bindings, JavaScript functions and signal handlers a sandbox's Quickshell runs per second, through qmlprofiler, with their busiest sources.
#
# Usage: ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/binding-rate.sh [SECONDS] [TOP]
#   Needs a sandbox started with --qml-debug PORT (Quickshell's QML
#   debugger, in a network namespace of its own that only qmlprofiler
#   joins; the port is read from the sandbox dir). Records SECONDS
#   (default 10) of whatever the sandbox is doing, so set the scene first
#   (the lyrics view open and playing, say), then prints the rate of each
#   kind and the TOP (default 15) sources by rate:
#     binding 0.4/s  javascript 1.2/s  handlingsignal 0.8/s
#        1.0/s  javascript      LyricLines.qml:42 onCurrentChanged
#   A source near the frame rate runs every frame. QMLPROFILER names the
#   qmlprofiler binary (default: on PATH, else nixpkgs-isla's
#   qtdeclarative, the shell's Qt).
set -uo pipefail

sandbox=${ISLA_SANDBOX:?set ISLA_SANDBOX (isla-sandbox start prints it)}
seconds=${1:-10}
top=${2:-15}
here=$(cd "$(dirname "$0")/../.." && pwd)
port=$(cat "$sandbox/qml-debug" 2>/dev/null) || {
  echo "binding-rate: start the sandbox with --qml-debug PORT" >&2
  exit 1
}
# The sandbox's Quickshell, which must not share our network namespace:
# its debugger listens on every interface.
pid=
for p in $(pgrep -f '/bin/\.?quickshell(-wrapped)? '); do
  if tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qx "ISLA_SANDBOX_OWNED=$sandbox"; then
    pid=$p
    break
  fi
done
[ -n "$pid" ] || {
  echo "binding-rate: no Quickshell in $sandbox" >&2
  exit 1
}
[ "$(readlink "/proc/$pid/ns/net")" != "$(readlink /proc/self/ns/net)" ] || {
  echo "binding-rate: Quickshell shares the host's network; restart the sandbox with --qml-debug" >&2
  exit 1
}
profiler=${QMLPROFILER:-$(command -v qmlprofiler)}
if [ -z "$profiler" ]; then
  profiler=$(nix build --no-link --print-out-paths --inputs-from "$here" nixpkgs-isla#qt6.qtdeclarative)/bin/qmlprofiler
fi
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

# Recording starts once attached, stops after SECONDS and is written out.
{
  sleep 1
  echo record
  sleep "$seconds"
  echo "flush $out/trace.qtd"
  sleep 2
  echo quit
} | nsenter --target "$pid" --user --net --preserve-credentials -- \
  "$profiler" --attach 127.0.0.1 --port "$port" --record off \
  --include binding,javascript,handlingsignal --interactive >"$out/log" 2>&1
[ -s "$out/trace.qtd" ] || {
  echo "binding-rate: no trace; qmlprofiler said:" >&2
  cat "$out/log" >&2
  exit 1
}

python3 - "$out/trace.qtd" "$seconds" "$top" <<'EOF'
import collections, os, sys
import xml.etree.ElementTree as ET

path, seconds, top = sys.argv[1], float(sys.argv[2]), int(sys.argv[3])
root = ET.parse(path).getroot()
events = {}
for ev in root.iter("event"):
    name = os.path.basename(ev.findtext("filename") or "") + ":" + (ev.findtext("line") or "?")
    detail = " ".join((ev.findtext("details") or "").split())[:60]
    events[ev.get("index")] = ((ev.findtext("type") or "?").lower(), name, detail)
counts = collections.Counter(r.get("eventIndex") for r in root.iter("range"))
kinds = collections.Counter()
for index, n in counts.items():
    kinds[events.get(index, ("?",))[0]] += n
print("  ".join(f"{k} {kinds[k] / seconds:.1f}/s" for k in ("binding", "javascript", "handlingsignal")))
for index, n in counts.most_common(top):
    kind, name, detail = events.get(index, ("?", "?", ""))
    print(f"{n / seconds:8.1f}/s  {kind:15} {name} {detail}")
EOF
