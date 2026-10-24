# isla-sandbox lifecycle of a running sandbox: find what it started, stop it,
# restart its Quickshell, list the running sandboxes.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

# Everything the sandbox starts carries ISLA_SANDBOX_OWNED=<dir>; the
# export lines do not set it, so a shell that sourced them is never matched.
owned_pids() {
  local env_file pid
  for env_file in /proc/[0-9]*/environ; do
    pid=${env_file#/proc/}
    pid=${pid%/environ}
    [ "$pid" = $$ ] && continue
    [ -O "/proc/$pid" ] || continue
    if { tr '\0' '\n' <"$env_file"; } 2>/dev/null | grep -qxF "ISLA_SANDBOX_OWNED=$1"; then
      echo "$pid"
    fi
  done
}

kill_owned() {
  local pids
  for _ in $(seq 50); do
    pids=$(owned_pids "$1")
    [ -z "$pids" ] && return 0
    # shellcheck disable=SC2086
    kill $pids 2>/dev/null || true
    sleep 0.1
  done
  pids=$(owned_pids "$1")
  # shellcheck disable=SC2086
  [ -z "$pids" ] || kill -9 $pids 2>/dev/null || true
}

# This sandbox's Quickshell processes: owned ones running its binary,
# wrapped or not (another sandbox of the same checkout has the same
# command line, so the command line cannot tell them apart).
owned_quickshell() {
  local pid exe qs
  qs=$(cat "$sandbox/quickshell")
  for pid in $(owned_pids "$sandbox"); do
    exe=$(readlink "/proc/$pid/exe" 2>/dev/null) || continue
    if [ "$exe" = "$(dirname "$qs")/.quickshell-wrapped" ] || [ "$exe" = "$qs" ]; then
      echo "$pid"
    fi
  done
}

cmd_stop() {
  need_sandbox
  [[ $sandbox == /tmp/isla-* && -O $sandbox ]] || die "refusing to stop $sandbox"
  # Quickshell first, so it exits with its compositor still up.
  # shellcheck disable=SC2046
  kill $(owned_quickshell) 2>/dev/null || true
  kill_owned "$sandbox"
  rm -rf "$sandbox"
}

# The island only: the lock screen (lock.qml, the same binary) is a
# process of its own that an island restart must leave alone.
cmd_restart() {
  local pid
  need_sandbox
  # A gone namespace says so here, before Quickshell is killed.
  ns_prefix
  for pid in $(owned_quickshell); do
    grep -qF lock.qml "/proc/$pid/cmdline" 2>/dev/null || kill "$pid" 2>/dev/null || true
  done
  sleep 0.5
  start_quickshell
}

cmd_list() {
  local d
  for d in /tmp/isla-*/; do
    if [ -f "$d/env" ] && [ -O "$d" ]; then
      echo "${d%/} $(cat "$d/configdir")"
    fi
  done
}
