#!/usr/bin/env bash
# The NixOS switch's runner: the user's switch command started as the transient user unit isla-switch (or its own session), its log, its end, and its state as JSON.
#
# Usage:
#   switch.sh start COMMAND   truncates the log, starts the run, prints its
#                             state once it runs (11: failed to start,
#                             12: one runs)
#   switch.sh stop            ends the run (SIGTERM to the unit, or to the
#                             run's process group), waits for it, prints
#                             the final state
#   switch.sh status          the run's state: running, ended, or ""
#   switch.sh wait            blocks until the run ends (no CPU: a lock),
#                             then prints the final state
#   switch.sh seen            marks the last end as shown by the island
#   switch.sh run COMMAND     the run itself (start runs it)
#
# Files under $XDG_RUNTIME_DIR/isla: `switch.log` (the command's stdout
# and stderr, truncated at each start) and `switch/`: `lock` (held by the
# run while it lives), `cancel` (stop asked), `seen` (the island showed
# the end) and `state.json`: { state: "running" or "ended", pid (the
# run's), unit (true under systemd), started, ended (ms), code (the
# command's exit status), cancelled }.
#
# The run lives outside the island, which the switch itself restarts: the
# transient user unit isla-switch (systemd-run --collect, so a finished
# unit leaves nothing behind), else its own session (setsid). The command
# gets ISLA_SWITCH=1, stdin from /dev/null, PATH (plus the user's Nix
# profiles), SSH_AUTH_SOCK and nix's variables, and nothing else of the
# island's; systemd-run passes it as written (--expand-environment=no). A
# command bash could not run ends 1, so bash's own 126 and 127 never pose
# as polkit's (own_code). Inside an isla-sandbox
# (ISLA_SANDBOX_OWNED) the run is always its own session, never a unit of
# the host's user manager, and only a command under the sandbox's
# directory runs (sandbox/fakes/switch_run.py).
set -u
self=$(readlink -f "$0")
base="${XDG_RUNTIME_DIR:?}/isla"
dir="$base/switch"
log="$base/switch.log"
unit=isla-switch

locked() {
  [ -e "$dir/lock" ] && ! flock -n "$dir/lock" true
}

state() {
  [ -s "$dir/state.json" ] || return 0
  jq -c --argjson seen "$([ -e "$dir/seen" ] && echo true || echo false)" '. + {seen: $seen}' "$dir/state.json"
}

# write STATE CODE: the state file, atomically, from the run's fields.
write() {
  jq -n --arg state "$1" --argjson code "$2" --argjson pid "$pid" --argjson unit "$under_unit" \
    --argjson started "$started" --argjson ended "$(date +%s%3N)" \
    --argjson cancelled "$([ -e "$dir/cancel" ] && echo true || echo false)" \
    '{state: $state, pid: $pid, unit: $unit, started: $started, ended: (if $state == "ended" then $ended else 0 end),
      code: $code, cancelled: $cancelled}' >"$dir/state.json.tmp" && mv -f "$dir/state.json.tmp" "$dir/state.json"
}

# A run that died without writing its end (SIGKILL, a crash): ended, as
# cancelled when stop was asked, else as failed.
settle() {
  locked && return
  [ -s "$dir/state.json" ] || return
  [ "$(jq -r .state "$dir/state.json")" = running ] || return
  local code=1
  [ -e "$dir/cancel" ] && code=143
  jq -c --argjson code "$code" --argjson ended "$(date +%s%3N)" --argjson cancelled "$([ -e "$dir/cancel" ] && echo true || echo false)" \
    '. + {state: "ended", code: $code, ended: $ended, cancelled: $cancelled}' "$dir/state.json" >"$dir/state.json.tmp" &&
    mv -f "$dir/state.json.tmp" "$dir/state.json"
}

systemd_ok() {
  [ -z "${ISLA_SANDBOX_OWNED:-}" ] && command -v systemd-run >/dev/null && systemctl --user show-environment >/dev/null 2>&1
}

start() {
  local cmd=$1 env=() v
  mkdir -p "$dir" && chmod 700 "$base" "$dir" || exit 11
  locked && exit 12
  if [ -n "${ISLA_SANDBOX_OWNED:-}" ] && [[ $cmd != "$ISLA_SANDBOX_OWNED"/* ]]; then
    echo "switch.sh: refusing to run $cmd inside a sandbox" >&2
    exit 11
  fi
  rm -f "$dir/state.json" "$dir/cancel" "$dir/seen"
  : >"$log" || exit 11
  if systemd_ok; then
    systemctl --user is-active --quiet "$unit" && exit 12
    # The user's profiles, where a command like update-sys may live: the
    # island's own PATH may lack them.
    for v in "$HOME/.nix-profile/bin" "/etc/profiles/per-user/${USER:-$(id -un)}/bin"; do
      [[ ":$PATH:" == *":$v:"* ]] || PATH="$PATH:$v"
    done
    for v in PATH SSH_AUTH_SOCK NIX_PATH NIX_CONFIG NIX_REMOTE NIX_SSL_CERT_FILE SSL_CERT_FILE \
      LOCALE_ARCHIVE TZDIR XDG_RUNTIME_DIR DBUS_SESSION_BUS_ADDRESS; do
      [ -n "${!v:-}" ] && env+=("--setenv=$v")
    done
    # --expand-environment=no: the manager would otherwise rewrite ${VAR}
    # and $$ in the command before bash sees it.
    systemd-run --user --unit="$unit" --collect --quiet --expand-environment=no --setenv=ISLA_SWITCH=1 --setenv=ISLA_SWITCH_UNIT=1 "${env[@]}" \
      "$(command -v bash)" "$self" run "$cmd" >/dev/null 2>&1 || exit 11
  else
    ISLA_SWITCH=1 setsid -f bash "$self" run "$cmd" </dev/null >/dev/null 2>&1 || exit 11
  fi
  # The run writes its state once it holds the lock.
  for _ in $(seq 50); do
    if [ -s "$dir/state.json" ]; then
      state
      exit 0
    fi
    sleep 0.1
  done
  exit 11
}

run() {
  local cmd=$1 child="" code=0
  pid=$$ started=$(date +%s%3N) under_unit=false
  [ "${ISLA_SWITCH_UNIT:-}" = 1 ] && under_unit=true
  unset ISLA_SWITCH_UNIT
  exec 9>"$dir/lock"
  flock -n 9 || exit 12
  export ISLA_SWITCH=1
  write running 0
  exec >>"$log" 2>&1 </dev/null
  # stop's SIGTERM (or the unit's) ends the command; the wait below then
  # returns its status.
  trap '[ -n "$child" ] && kill -TERM "$child" 2>/dev/null' TERM INT HUP
  bash -c "$cmd" 9>&- &
  child=$!
  while :; do
    wait "$child"
    code=$?
    kill -0 "$child" 2>/dev/null || break
  done
  code=$(own_code "$cmd" "$code")
  write ended "$code"
  exit "$code"
}

# bash's own 126 and 127 (the command not executable, not found) would
# read as the switch's polkit outcomes: they become 1 when the log's last
# line is bash's own word for the command's first word (past VAR=value).
own_code() {
  local cmd=$1 code=$2 word last
  [ "$code" = 126 ] || [ "$code" = 127 ] || {
    echo "$code"
    return
  }
  for word in $cmd; do
    [[ $word == [A-Za-z_]*=* ]] || break
  done
  last=$(grep -v '^[[:space:]]*$' "$log" | tail -n 1)
  if [[ $last == *": $word: command not found" || $last == *": $word: Permission denied" || $last == *": $word: No such file or directory" ]]; then
    echo 1
  else
    echo "$code"
  fi
}

stop() {
  locked || {
    settle
    state
    exit 0
  }
  : >"$dir/cancel"
  if [ "$(jq -r .unit "$dir/state.json" 2>/dev/null)" = true ]; then
    systemctl --user stop "$unit" 2>/dev/null
  else
    kill -TERM -- "-$(jq -r .pid "$dir/state.json")" 2>/dev/null
  fi
  flock -w 30 "$dir/lock" true
  settle
  state
}

status() {
  settle
  state
}

wait_end() {
  [ -e "$dir/lock" ] && flock -s "$dir/lock" true
  settle
  state
}

case "${1:-}" in
start) start "$2" ;;
stop) stop ;;
status) status ;;
wait) wait_end ;;
seen) [ -d "$dir" ] && : >"$dir/seen" ;;
run) run "$2" ;;
*)
  echo "usage: switch.sh start COMMAND|stop|status|wait|seen" >&2
  exit 2
  ;;
esac
