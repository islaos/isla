# shellcheck shell=bash
# shellcheck disable=SC2154
# The recorder's state helpers and the commands that only read or end it: the lock, state.json, the audio choice, stop, status and wait.
# Sourced by record.sh, which owns `dir` and the run's fields.

locked() {
  [ -e "$dir/lock" ] && ! flock -n "$dir/lock" true
}

state() {
  [ -s "$dir/state.json" ] && cat "$dir/state.json"
}

# write STATE [ERROR]: the state file, atomically, from the run's fields.
write() {
  jq -n --arg state "$1" --arg error "${2:-}" --arg file "$file" --arg monitor "$monitor" \
    --argjson region "$region" --arg target "$target" --arg audio "$audio" --argjson started "$started" \
    --argjson ended "$(date +%s%3N)" \
    '{state: $state, file: $file, monitor: $monitor, region: ($region == 1), target: $target,
      audio: $audio, started: $started, ended: $ended, error: $error}' \
    >"$dir/state.json.tmp" && mv -f "$dir/state.json.tmp" "$dir/state.json"
}

# audio_choice NAME: the audio choice, the old MIC flag read as one;
# anything else is none.
audio_choice() {
  case $1 in
  mic | 1) echo mic ;;
  system | both) echo "$1" ;;
  *) echo none ;;
  esac
}

stop() {
  locked || {
    state
    exit 0
  }
  : >"$dir/stopping"
  [ -s "$dir/child" ] && kill -INT "$(cat "$dir/child")" 2>/dev/null
  flock -w 30 "$dir/lock" true
  state
}

status() {
  if locked; then state; fi
  exit 0
}

wait_end() {
  [ -e "$dir/lock" ] && flock -s "$dir/lock" true
  state
}
