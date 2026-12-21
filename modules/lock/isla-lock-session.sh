# isla-lock-session: runs Isla's lock screen (shell/lock.qml, a Quickshell process of its own) and starts it again if it dies while locked; isla-lock.service's ExecStart.
# shellcheck shell=bash
#
# Started only through isla-lock.service (modules/lock/default.nix), so the
# lock lives in a cgroup of its own and never dies with the unit that asked
# for it (isla-idle, the island); the sandbox, which has no user manager,
# runs it directly (tools/lock/sandbox-lock.sh). One at a time: the flock
# below, held for its whole life, which isla-lock and the island's Suspend
# probe to tell a live lock.
#
# The lock screen's exit codes (shell/lock/LockSession.qml): 10 the user
# unlocked; 3 the compositor refused the lock (another locker holds it, or
# no ext-session-lock); 4 the compositor ended a lock it had confirmed.
# Those end this script. Anything else, 0 included (`qs kill`, a crash, a
# kill -9), left the compositor locked (ext-session-lock fails closed), so
# the lock screen starts again and takes the lock back, which Hyprland
# allows with misc:allow_session_lock_restore. A lock screen that does not
# lock within 10 s (the watchdog below) is stopped and counts as a crash.
# Before each restart the compositor must still be there (its socket and
# its instance folder; a Hyprland that exits takes the lock screen's
# connection with it, so this is how the supervisor ends with the
# session), and at most `max_restarts` restarts run in `window` seconds, a
# second apart after the first: a lock screen that cannot start never
# loops forever.
#
# logind's LockedHint, which the lock screen sets once the compositor has
# every screen covered, is cleared here: as this starts (a hint left by a
# lock that died must not pass for this one, so the island waits for a
# fresh one) and after a final exit. Quickshell's crash handler stays off
# (QS_DISABLE_CRASH_HANDLER): it would relaunch the lock in the same
# process and hide the crash from this loop.
#
# ISLA_LOCK_QS (Quickshell's qs), ISLA_LOCK_CONFIG (lock.qml) and
# ISLA_LOCK_PAM_DIR come from the wrapper modules/lock/default.nix builds,
# which pins them over whatever the environment holds.

: "${ISLA_LOCK_QS:?}" "${ISLA_LOCK_CONFIG:?}" "${XDG_RUNTIME_DIR:?}" "${WAYLAND_DISPLAY:?}" "${HYPRLAND_INSTANCE_SIGNATURE:?}"
export ISLA_LOCK_PAM_DIR QS_DISABLE_CRASH_HANDLER=1

max_restarts=5
window=60

compositor_up() {
  local socket=$WAYLAND_DISPLAY
  [[ $socket == /* ]] || socket=$XDG_RUNTIME_DIR/$socket
  [ -S "$socket" ] && [ -d "$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE" ]
}

# SetLockedHint(false) on the user's display session (logind's "auto").
hint_off() {
  local path
  path=$(busctl --system call org.freedesktop.login1 /org/freedesktop/login1 \
    org.freedesktop.login1.Manager GetSession s auto 2>/dev/null | sed -n 's/^o "\(.*\)"$/\1/p') || true
  if [ -z "$path" ] ||
    ! busctl --system call org.freedesktop.login1 "$path" org.freedesktop.login1.Session SetLockedHint b false >/dev/null 2>&1; then
    echo "isla-lock: could not clear logind's locked hint" >&2
  fi
}

# A request right after an unlock waits for that lock's last second.
exec 9>"$XDG_RUNTIME_DIR/isla-lock.lock"
flock -w 3 9 || exit 0
compositor_up || {
  echo "isla-lock: no compositor ($WAYLAND_DISPLAY)" >&2
  exit 1
}
hint_off

# The lock screen in the background, so the watchdog can see it come up:
# it writes $up once the compositor confirmed every screen locked
# (shell/lock/LockSession.qml). One that has not after `up_within`
# seconds (its QML failed to load and Quickshell sits with no root, or it
# hangs) is killed, and counts as a crash. 10 s leaves a cold first start
# under load its margin; the time each lock took is logged ("locked in N
# ms", from the start to the marker's mtime) so the margin shows in the
# journal. Sets `code`.
run_lock() {
  local i start took
  rm -f "$up"
  start=$(date +%s%3N)
  "$ISLA_LOCK_QS" -p "$ISLA_LOCK_CONFIG" 9>&- &
  qs=$!
  for ((i = 0; i < up_within * 10; i++)); do
    [ -e "$up" ] && break
    kill -0 "$qs" 2>/dev/null || break
    sleep 0.1
  done
  if [ -e "$up" ]; then
    took=$(($(date -r "$up" +%s%3N) - start))
    echo "isla-lock: locked in $took ms" >&2
  elif kill -0 "$qs" 2>/dev/null; then
    echo "isla-lock: the lock screen did not lock within ${up_within}s, stopping it" >&2
    kill -TERM "$qs" 2>/dev/null || true
    for ((i = 0; i < 20; i++)); do
      kill -0 "$qs" 2>/dev/null || break
      sleep 0.1
    done
    kill -KILL "$qs" 2>/dev/null || true
  fi
  code=0
  wait "$qs" || code=$?
  qs=""
  rm -f "$up"
}

up=$XDG_RUNTIME_DIR/isla-lock.up
up_within=10
qs=""
# Stopped (the unit, a signal): the lock screen goes with it.
trap 'if [ -n "$qs" ]; then kill -TERM "$qs" 2>/dev/null; fi; exit 1' TERM INT HUP

restarts=()
while :; do
  run_lock
  case $code in
  10 | 3 | 4)
    hint_off
    exit 0
    ;;
  esac
  if ! compositor_up; then
    echo "isla-lock: the lock screen ended with $code and the compositor is gone" >&2
    hint_off
    exit 1
  fi
  now=$(date +%s)
  recent=()
  for t in "${restarts[@]}"; do
    if [ $((now - t)) -lt "$window" ]; then recent+=("$t"); fi
  done
  if [ "${#recent[@]}" -ge "$max_restarts" ]; then
    echo "isla-lock: the lock screen failed $max_restarts times in ${window}s, giving up" >&2
    exit 1
  fi
  if [ "${#restarts[@]}" -gt 0 ]; then sleep 1; fi
  restarts=("${recent[@]}" "$now")
  echo "isla-lock: the lock screen ended with $code, starting it again (${#restarts[@]} in ${window}s)" >&2
done
