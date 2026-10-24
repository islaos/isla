#!/usr/bin/env bash
# Checks isla-system's polkit agent against the real polkitd binary on a throwaway system bus: the wire signatures, registration for the display session, and unregistering. Nothing authenticates and the host's polkit is never touched.
#
# Usage: tools/polkit/real-polkitd-check.sh
#   POLKITD       the polkitd to run (default: the host's, from its unit)
#   ISLA_SYSTEM_BIN  the helper to check (default: nix build .#isla-system)
#
# A private dbus-daemon is the system bus for everything here
# (DBUS_SYSTEM_BUS_ADDRESS); a fake logind (dbusmock) on it names the
# host's display session id, read once with `loginctl` (read only).
# polkitd runs unprivileged in a user namespace mapped to polkituser, the
# user it would switch to. isla-system runs in a transient user scope, as
# the quickshell user service would, so polkitd finds its session through
# the user's display like on the desk. It is fenced as in a sandbox
# (ISLA_SANDBOX_OWNED, a helper of /bin/false): no request ever begins,
# and even one could never reach the real helper. Needs nix, unshare with
# --map-user, systemd-run --user, and a `polkituser` account (NixOS).
set -euo pipefail
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}

repo=$(cd "$(dirname "$0")/../.." && pwd)
polkitd=${POLKITD:-$(systemctl show polkit -p ExecStart --value | grep -o 'path=[^ ;]*' | head -1 | cut -d= -f2)}
[ -x "$polkitd" ] || {
  echo "real-polkitd-check: no polkitd (set POLKITD)" >&2
  exit 2
}
bin=${ISLA_SYSTEM_BIN:-$(nix build --no-link --print-out-paths "$repo#isla-system")/bin/isla-system}
rev=$(jq -r .nodes.nixpkgs.locked.rev "$repo/flake.lock")
py=$(nix build --no-link --print-out-paths --impure --expr \
  "(builtins.getFlake \"github:NixOS/nixpkgs/$rev\").legacyPackages.\${builtins.currentSystem}.python3.withPackages (ps: [ps.python-dbusmock ps.dbus-python ps.pygobject3])")/bin/python3
session=$(env -u DBUS_SYSTEM_BUS_ADDRESS loginctl show-user "$(id -u)" -p Display --value)
[ -n "$session" ] || {
  echo "real-polkitd-check: this user has no display session" >&2
  exit 2
}

dir=$(mktemp -d /tmp/isla-polkitd-check-XXXXXX)
pids=()
unit=isla-polkitd-check-$$
# Run by the EXIT trap below.
# shellcheck disable=SC2329
cleanup() {
  exec 3>&- 2>/dev/null || true
  systemctl --user stop "$unit.scope" 2>/dev/null || true
  kill "${pids[@]}" 2>/dev/null || true
  rm -rf "$dir"
}
trap cleanup EXIT
mkdir -p "$dir/r"
cat >"$dir/bus.conf" <<EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig><type>system</type><listen>unix:path=$dir/r/system_bus_socket</listen><auth>EXTERNAL</auth>
<policy context="default"><allow user="*"/><allow own="*"/><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/></policy></busconfig>
EOF
cat >"$dir/logind.py" <<EOF
# The fake logind: the user's Display is the host's display session id.
import os, pwd
import dbus, dbusmock
from dbusmock.templates import logind
from dbusmock.templates.logind import *  # noqa: F403
def load(mock, parameters):
    logind.load(mock, parameters)
    uid = os.getuid()
    mock.AddSession("$session", "seat0", dbus.UInt32(uid), pwd.getpwuid(uid).pw_name, True)
    display = dbus.Struct(("$session", dbus.ObjectPath("/org/freedesktop/login1/session/$session")), signature="so")
    dbusmock.get_object(f"/org/freedesktop/login1/user/{uid}").Set("org.freedesktop.login1.User", "Display", display)
    mock.AddMethods(logind.MAIN_IFACE, [("GetUser", "u", "o", 'ret = "/org/freedesktop/login1/user/%d" % args[0]')])
EOF
export DBUS_SYSTEM_BUS_ADDRESS=unix:path=$dir/r/system_bus_socket
"$(type -P dbus-daemon)" --config-file="$dir/bus.conf" --nofork --nopidfile >"$dir/bus.log" 2>&1 &
pids+=($!)
sleep 0.5
"$py" -m dbusmock --system -t "$dir/logind.py" >"$dir/logind.log" 2>&1 &
pids+=($!)
unshare --map-user=polkituser --map-group=polkituser "$polkitd" >"$dir/polkitd.log" 2>&1 &
pids+=($!)
sleep 2
grep -q "Connected to the system bus" "$dir/polkitd.log" || {
  cat "$dir/polkitd.log" >&2
  echo "real-polkitd-check: polkitd did not start" >&2
  exit 1
}
echo "polkitd: $polkitd, display session $session"

fails=0
check() {
  if [ "$2" = "$3" ]; then echo "ok    $1"; else
    echo "FAIL  $1: got $2, want $3"
    fails=$((fails + 1))
  fi
}

# Registers an agent at PATH for the session, the path sent with type KIND
# (s or o): prints "accepted", or polkitd's error name and message. It runs in
# a user scope: polkitd takes an agent only from a process whose session
# it can find.
cat >"$dir/probe.py" <<'EOF'
import sys, dbus
session, path, kind = sys.argv[1:4]
a = dbus.SystemBus().get_object("org.freedesktop.PolicyKit1", "/org/freedesktop/PolicyKit1/Authority", introspect=False)
subject = dbus.Struct(("unix-session", {"session-id": dbus.String(session, variant_level=1)}), signature="sa{sv}")
value = dbus.ObjectPath(path) if kind == "o" else path
try:
    a.RegisterAuthenticationAgent(subject, "C", value, dbus_interface="org.freedesktop.PolicyKit1.Authority", signature="(sa{sv})s" + kind)
    print("accepted")
except dbus.exceptions.DBusException as e:
    print(e.get_dbus_name(), e.get_dbus_message())
EOF
probe() {
  systemd-run --user --scope --quiet -- env DBUS_SYSTEM_BUS_ADDRESS="$DBUS_SYSTEM_BUS_ADDRESS" \
    "$py" "$dir/probe.py" "$session" "$@"
}

# An object path where polkitd declares a string: refused.
refused=$(probe /x o | cut -d' ' -f1)
check "an o path is refused" "$refused" org.freedesktop.DBus.Error.InvalidArgs

mkfifo "$dir/in"
systemd-run --user --scope --quiet --unit="$unit" -- env \
  DBUS_SYSTEM_BUS_ADDRESS="$DBUS_SYSTEM_BUS_ADDRESS" DBUS_SESSION_BUS_ADDRESS="unix:path=$dir/no-session" \
  ISLA_SANDBOX_OWNED="$dir" ISLA_POLKIT=1 ISLA_POLKIT_HELPER=/bin/false ISLA_SYSTEM_GPU=0 \
  "$bin" <"$dir/in" >"$dir/out" 2>"$dir/err" &
exec 3>"$dir/in"
sleep 2
registered=$(grep -o '"event":"polkitAgent","registered":[a-z]*' "$dir/out" | tail -1 | cut -d: -f3)
check "isla-system registers with polkitd" "$registered" true
echo "      $(grep 'isla-system: polkit:' "$dir/err" || echo 'the agent logged no polkit error')"

# A second agent for the same session: polkitd keeps the first.
check "polkitd refuses a second agent for the session" "$(probe /second s)" \
  "org.freedesktop.PolicyKit1.Error.Failed An authentication agent already exists for the given subject"

# stdin closes: the agent unregisters, and the session takes another one.
exec 3>&-
sleep 1
check "isla-system unregisters when stdin closes" "$(probe /after s)" accepted
exit $((fails > 0))
