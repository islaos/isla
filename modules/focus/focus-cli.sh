#!/usr/bin/env bash
# The `focus` command: what Focus blocks now, and `focus pause`, which waits 60 s before it opens everything for 15 minutes.
#
# Reads root's status.json and writes the user's pause-until, as the
# island's Unlock does (modules/focus). ISLA_FOCUS_DIR moves the folder.
set -euo pipefail

dir=${ISLA_FOCUS_DIR:-/var/lib/focus}
status=$dir/status.json
wait_seconds=60
pause_seconds=900

field() {
  jq -r "$1" "$status" 2>/dev/null || echo ""
}

show() {
  if [ ! -f "$status" ]; then
    echo "Focus is not running on this computer."
  elif [ -n "$(field '.offUntil // ""')" ]; then
    echo "Time off: nothing blocked through $(field .offUntil)."
  elif [ "$(field .active)" = true ]; then
    echo "Blocking $(field '.sites | length') sites and $(field '.apps | length') apps until $(field .windowEnd)."
  elif [ "$(field '.pausedUntil > 0')" = true ]; then
    echo "Paused until $(date -d "@$(field .pausedUntil)" +%H:%M)."
  else
    echo "Not blocking now."
  fi
}

pause() {
  if [ "$(field .active)" != true ]; then
    echo "Nothing to pause: the block is not on."
    return 0
  fi
  echo "Pausing the block for $((pause_seconds / 60)) minutes."
  echo "Is this really what you want to do right now? Ctrl-C to give up."
  for ((i = wait_seconds; i > 0; i--)); do
    printf '\r  %2ds ' "$i"
    sleep 1
  done
  echo "$(($(date +%s) + pause_seconds))" >"$dir/pause-until"
  printf '\rPaused until %s.\n' "$(date -d "+$pause_seconds seconds" +%H:%M)"
}

case "${1:-status}" in
status) show ;;
pause) pause ;;
*)
  echo "usage: focus [status|pause]" >&2
  exit 2
  ;;
esac
