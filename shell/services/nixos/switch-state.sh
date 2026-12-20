# shellcheck shell=bash
# shellcheck disable=SC2154
# The switch's state file and the commands that only read or end it: the lock, state.json, a run that died unwritten (settle), stop, status and wait.
# Sourced by switch.sh, which owns `dir`, `log` and `unit`.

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
