#!/usr/bin/env bash
# The login screen in isla-sandbox: this checkout's shell/greeter.qml as a Quickshell process of its own over the sandbox's compositor, answering from the greetd mock (the password `isla` signs in, anything else shakes), with a fake /etc/passwd and cache folder of its own.
#
# Runs with the sandbox's environment (`isla-sandbox run`, or ISLA_SANDBOX set):
#   sandbox-greeter.sh [start [USERS]]  the greeter, USERS accounts (default 3; 1 shows no list)
#   sandbox-greeter.sh stop             ends it
#   sandbox-greeter.sh log              prints its log
# It covers every sandbox screen with an exclusive-keyboard layer, so stop it
# before driving the island again. Launching the session only logs
# (`isla-greeter mock: launch ...`); power calls land in $sandbox/greeter/power.log; the last user goes to $sandbox/greeter/cache.
set -euo pipefail

here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
root=$(dirname "$(dirname "$here")")
sandbox=${ISLA_SANDBOX_OWNED:?run inside an isla-sandbox: isla-sandbox run}
dir=$sandbox/greeter

people=(
  "mara:x:1000:100:Mara Ellis,,,:/home/mara:/bin/bash"
  "jon:x:1001:100:Jon Park,,,:/home/jon:/bin/bash"
  "ines:x:1002:100:Ines Rao,,,:/home/ines:/bin/bash"
)

stop() {
  [ -f "$dir/pid" ] && kill "$(cat "$dir/pid")" 2>/dev/null || true
  rm -f "$dir/pid"
}

case ${1:-start} in
start)
  count=${2:-3}
  stop
  mkdir -p "$dir/cache" "$dir/state/isla" "$dir/bin"
  # Power buttons call logind through busctl: a stand-in only logs, so a countdown never reaches the host.
  printf '#!/bin/sh\necho "busctl $*" >>"%s/power.log"\n' "$dir" >"$dir/bin/busctl"
  chmod +x "$dir/bin/busctl"
  echo '{"appearance":"dark"}' >"$dir/state/isla/state.json"
  {
    echo "root:x:0:0:root:/root:/bin/bash"
    echo "nobody:x:65534:65534::/var/empty:/usr/sbin/nologin"
    printf '%s\n' "${people[@]:0:count}"
  } >"$dir/passwd"
  env PATH="$dir/bin:$PATH" ISLA_GREETER_MOCK=1 ISLA_GREETER_BACKDROP="$root/modules/greeter/backdrop.png" ISLA_GREETER_PASSWD="$dir/passwd" ISLA_GREETER_CACHE="$dir/cache" XDG_STATE_HOME="$dir/state" QS_DISABLE_CRASH_HANDLER=1 \
    setsid "$(cat "$sandbox/quickshell")" -p "$root/shell/greeter.qml" >"$dir/greeter.log" 2>&1 </dev/null &
  echo $! >"$dir/pid"
  echo "isla-greeter: $dir/greeter.log"
  ;;
stop) stop ;;
log) cat "$dir/greeter.log" ;;
*)
  sed -n '2,11p' "${BASH_SOURCE[0]}" >&2
  exit 2
  ;;
esac
