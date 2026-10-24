# isla-sandbox system fakes: a private system bus with python-dbusmock
# services on it, and GameMode on the sandbox's session bus, so system
# settings tested in the sandbox never reach the real machine, and the
# `fake` command that drives them.
# sandbox, prog and lib_dir are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

fakes_dir=$(dirname "$lib_dir")/fakes

# NetworkManager, BlueZ, power profiles and logind are Isla's own templates
# (fakes/templates); UPower and polkit are dbusmock's stock ones. GameMode
# (fakes/session/isla_gamemode) lives on the session bus, as gamemoded does.
system_fakes() {
  printf '%s\n' "$fakes_dir"/templates/isla_*.py upower polkitd
}

session_fake() {
  printf '%s\n' "$fakes_dir/session/isla_gamemode.py"
}

# No <servicedir>, so nothing is ever activated on it; anyone may own any
# name and call anything, as on a test bus.
write_system_bus_conf() {
  cat >"$1" <<EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>system</type>
  <listen>unix:path=$sandbox/r/system_bus_socket</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow user="*"/>
    <allow own="*"/>
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
  </policy>
</busconfig>
EOF
}

# The bus, then one dbusmock process per service, each logging its calls
# to $sandbox/fakes/<name>.log. write_env pointed DBUS_SYSTEM_BUS_ADDRESS
# at this bus for everything the sandbox runs; GameMode joins the session
# bus start_session_bus brought up.
start_system_fakes() {
  local t name
  mkdir -p "$sandbox/fakes"
  write_system_bus_conf "$sandbox/system-bus.conf"
  in_sandbox setsid "$(resolve dbus-daemon)" --config-file="$sandbox/system-bus.conf" --nofork --nopidfile \
    >"$sandbox/fakes/bus.log" 2>&1 </dev/null &
  for _ in $(seq 50); do
    [ -S "$sandbox/r/system_bus_socket" ] && [ -S "$sandbox/r/bus" ] && break
    sleep 0.1
  done
  while IFS= read -r t; do
    name=$(basename "$t" .py)
    in_sandbox setsid "$(resolve python3)" -m dbusmock --system -t "$t" -l "$sandbox/fakes/$name.log" \
      >>"$sandbox/fakes/$name.out" 2>&1 </dev/null &
  done < <(system_fakes)
  t=$(session_fake)
  name=$(basename "$t" .py)
  in_sandbox setsid "$(resolve python3)" -m dbusmock --session -t "$t" -l "$sandbox/fakes/$name.log" \
    >>"$sandbox/fakes/$name.out" 2>&1 </dev/null &
  # tailscaled's LocalAPI (write_env points ISLA_TAILSCALE_SOCKET here), so
  # the Tailscale glance never reads or changes the host's tailscaled.
  in_sandbox setsid "$(resolve python3)" "$fakes_dir/tailscaled.py" serve "$sandbox/r/tailscaled.sock" \
    >>"$sandbox/fakes/tailscaled.out" 2>&1 </dev/null &
  if ! in_sandbox python3 "$fakes_dir/fake.py" wait; then
    tail -n 5 "$sandbox"/fakes/*.out >&2 || true
    die "the system fakes did not come up, output above"
  fi
}

cmd_fake() {
  need_sandbox
  case ${1:-} in
  stream)
    shift
    cmd_stream "$@"
    ;;
  tailscale)
    shift
    [ -S "$sandbox/r/tailscaled.sock" ] || die "no fake tailscaled: start the sandbox with --with-system-fakes"
    in_sandbox python3 "$fakes_dir/tailscaled.py" ctl "$sandbox/r/tailscaled.sock" "$@"
    ;;
  switch)
    shift
    [ -S "$sandbox/r/isla/switch.sock" ] || die "isla-system is not listening on $sandbox/r/isla/switch.sock"
    in_sandbox python3 "$fakes_dir/switch.py" "$sandbox/r/isla/switch.sock" "$@"
    ;;
  capture | camera | share)
    local area=$1
    shift
    "cmd_$area" "$@"
    ;;
  *)
    [ -S "$sandbox/r/system_bus_socket" ] || die "no system fakes: start the sandbox with --with-system-fakes"
    in_sandbox python3 "$fakes_dir/fake.py" "$@"
    ;;
  esac
}
