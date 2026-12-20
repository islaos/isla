# shellcheck shell=bash
# shellcheck disable=SC2034,SC2154
# The recording itself: the runner `run` (flock, gpu-screen-recorder, the final state) that `start` launches in a user unit or its own session.
# Sourced by record.sh, which owns `dir` and the run's fields.

# The runner ignores SIGINT when its parent did (a shell cannot trap a
# signal ignored on entry, and the island's processes start that way), so
# stop signals the recorder itself, which installs its own handler, and
# leaves `stopping` for the runner to read. A unit's stop (KillSignal
# SIGINT to the whole unit) reaches both.
run() {
  local gsr=gpu-screen-recorder child="" args
  target=$1 monitor=$2 audio=$3 file=$4 region=0 started=$(date +%s%3N)
  exec 9>"$dir/lock"
  flock -n 9 || exit 12
  rm -f "$dir/stopping"
  echo $$ >"$dir/pid"
  if [[ $target == *x*+*+* ]]; then
    region=1
    args=(-w region -region "$target")
  else
    args=(-w "$target")
  fi
  args+=(-f 60 -c mp4 -cursor "${5:-yes}" -o "$file")
  case $audio in
  mic) args+=(-a default_input) ;;
  system) args+=(-a default_output) ;;
  both) args+=(-a "default_output|default_input") ;;
  esac
  [ -n "${ISLA_SANDBOX_OWNED:-}" ] && [ -n "${ISLA_GSR:-}" ] && gsr=$ISLA_GSR
  trap ': >"$dir/stopping"; [ -n "$child" ] && kill -INT "$child" 2>/dev/null' INT TERM HUP
  "$gsr" "${args[@]}" >"$dir/log" 2>&1 &
  child=$!
  echo "$child" >"$dir/child"
  write recording
  # wait returns early for a trapped signal; the recorder is gone once
  # kill -0 fails.
  while :; do
    wait "$child"
    kill -0 "$child" 2>/dev/null || break
  done
  rm -f "$dir/pid" "$dir/child"
  # Saved once stopped, whatever status the recorder ends with. One
  # that ended by itself (a full disk, a monitor gone, a crash) with
  # frames on disk "ended": the file is kept and shown.
  local why
  why=$(grep -v '^\s*$' "$dir/log" | tail -n 1 | cut -c1-200)
  if [ -s "$file" ] && [ -e "$dir/stopping" ]; then
    write saved
  elif [ -s "$file" ]; then
    write ended "$why"
  else
    write failed "$why"
  fi
  rm -f "$dir/stopping"
}
