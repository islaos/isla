# isla-sandbox session bus: the private D-Bus daemon everything in the sandbox talks on.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

# Private session bus; services it activates inherit the sandbox env. A
# host without /etc/dbus-1 (the Ubuntu CI runner, with dbus from Nix) gets
# the config that ships with this dbus-daemon instead.
start_session_bus() {
  local conf=(--session) bin
  if [ ! -e /etc/dbus-1/session.conf ]; then
    bin=$(realpath "$(resolve dbus-daemon)")
    conf=(--config-file="${bin%/bin/*}/share/dbus-1/session.conf")
  fi
  in_sandbox setsid dbus-daemon "${conf[@]}" --address="unix:path=$sandbox/r/bus" --nofork --nopidfile \
    >"$sandbox/dbus.log" 2>&1 </dev/null &
  for _ in $(seq 100); do
    [ ! -S "$sandbox/r/bus" ] || return 0
    sleep 0.1
  done
  cat "$sandbox/dbus.log" >&2
  die "the session bus did not come up, log above"
}
