# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154
# The run itself: the user's command under a lock with its state written at start and end, and bash's own 126 and 127 told from the command's.
# Sourced by switch.sh, which owns `dir`, `log` and `unit`.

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
