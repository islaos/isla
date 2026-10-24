# isla-lock: locks the session with Isla's lock screen by starting isla-lock.service; a no-op while a lock runs. hypridle's lock_cmd, Super+L and the island's Lock run it.
# shellcheck shell=bash
#
# The lock runs in its own unit (isla-lock-session.sh under
# isla-lock.service), never in the caller's cgroup: hypridle or the island
# stopping, restarting or being switched must not take the lock with it.
# The lock's supervisor holds $XDG_RUNTIME_DIR/isla-lock.lock (exclusive)
# while it runs; this only checks it (shared, so two checks never block
# each other, and the island's Suspend probe never mistakes one for a
# lock). Free: no lock, so the unit starts. Held for 3 s: a live lock,
# nothing to do. Held, then free within 3 s: a lock that just ended, so
# this one locks again instead of being lost.

: "${XDG_RUNTIME_DIR:?}"

exec 9>"$XDG_RUNTIME_DIR/isla-lock.lock"
flock -s -w 3 9 || exit 0
exec 9>&-
# The supervisor exited a moment ago: systemd may not have seen it yet.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  systemctl --user is-active --quiet isla-lock.service || break
  sleep 0.05
done
exec systemctl --user start isla-lock.service
