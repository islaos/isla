# isla-sandbox system fakes: a private system bus with python-dbusmock
# services on it, and GameMode on the sandbox's session bus, so system
# settings tested in the sandbox never reach the real machine, and the
# `fake` command that drives them.
# sandbox, prog and lib_dir are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

fakes_dir=$(dirname "$lib_dir")/fakes

# NetworkManager, BlueZ, power profiles and logind are Isla's own templates
# (fakes/templates), polkit too (fakes/polkit, with its fake agent helper);
# UPower is dbusmock's stock one. GameMode (fakes/session/isla_gamemode)
# lives on the session bus, as gamemoded does.
system_fakes() {
  printf '%s\n' "$fakes_dir"/templates/isla_*.py "$fakes_dir/polkit/isla_polkit.py" upower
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
  # The polkit agent helper isla-system runs here (ISLA_POLKIT_HELPER,
  # write_env): the fake, never polkit's setuid one.
  printf '#!/bin/sh\nexec %s %s "$@"\n' "$(resolve python3)" "$fakes_dir/polkit/helper.py" >"$sandbox/polkit-helper"
  chmod 700 "$sandbox/polkit-helper"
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
  # Wallhaven's API and images (write_env points ISLA_WALLHAVEN_SOCKET
  # here), so the Wallhaven browser never reaches wallhaven.cc.
  in_sandbox setsid "$(resolve python3)" "$fakes_dir/wallhaven.py" serve "$sandbox/r/wallhaven.sock" \
    >>"$sandbox/fakes/wallhaven.out" 2>&1 </dev/null &
  # Steam's Web API and Workshop previews (write_env points
  # ISLA_STEAM_SOCKET here) and a Steam root with a Wallpaper Engine library
  # under $sandbox/steam and $sandbox/media (ISLA_STEAM_ROOT), so the
  # Workshop never reaches Steam or reads the host's Steam folder.
  in_sandbox setsid "$(resolve python3)" "$fakes_dir/steam/api.py" serve "$sandbox/r/steam.sock" \
    >>"$sandbox/fakes/steam.out" 2>&1 </dev/null &
  in_sandbox python3 "$fakes_dir/steam/library.py" "$sandbox" build "$(resolve ffmpeg)" \
    >>"$sandbox/fakes/steam-library.out" 2>&1 </dev/null ||
    die "the fake Steam library did not build, see $sandbox/fakes/steam-library.out"
  mv "$sandbox/media/SDDA" "$sandbox/media/.SDDA-store"
  steam_drive mount 0 || die "could not mount the fake Steam drive"
  if ! in_sandbox python3 "$fakes_dir/fake.py" wait; then
    tail -n 5 "$sandbox"/fakes/*.out >&2 || true
    die "the system fakes did not come up, output above"
  fi
}

# The fake removable drive under $sandbox/media/SDDA, mounted as a real
# mount (a bind of .SDDA-store) in the sandbox's namespace, so its
# mount table changes as with udisks: `mount` makes the mount point,
# waits DELAY seconds (2 from `fake steam mount`: past isla-system's
# 0.8 s settle, so only the mount table tells), then mounts; `unmount`
# unmounts, then removes the mount point.
steam_drive() {
  local pid store=$sandbox/media/.SDDA-store point=$sandbox/media/SDDA
  pid=$(cut -d' ' -f1 "$sandbox/namespace")
  [ -d "$store" ] || die "no fake Steam drive: start the sandbox with --with-system-fakes"
  # util-linux's own mount tools, never the setuid wrappers on PATH; in the
  # pid namespace too, whose /proc they read (/proc/self/mountinfo).
  # shellcheck disable=SC2016 # expanded by the inner bash, from its arguments
  "$(resolve nsenter)" --target "$pid" --user --mount --pid --preserve-credentials --keep-caps \
    "$(resolve bash)" -c 'set -eu
      if [ "$1" = mount ]; then
        if "$5" -q "$3"; then exit 0; fi
        mkdir -p "$3"; sleep "$4"; "$6" --bind "$2" "$3"
      else
        if "$5" -q "$3"; then "$7" "$3"; fi
        rmdir "$3" 2>/dev/null || true
      fi' _ "$1" "$store" "$point" "${2:-2}" "$(resolve mountpoint)" "$(resolve mount)" "$(resolve umount)"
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
  wallhaven)
    shift
    [ -S "$sandbox/r/wallhaven.sock" ] || die "no fake Wallhaven: start the sandbox with --with-system-fakes"
    in_sandbox python3 "$fakes_dir/wallhaven.py" ctl "$sandbox/r/wallhaven.sock" "$@"
    ;;
  steam)
    shift
    case ${1:-} in
    we | empty | fill | fresh | items | add | clips | running)
      [ -d "$sandbox/steam" ] || die "no fake Steam library: start the sandbox with --with-system-fakes"
      in_sandbox python3 "$fakes_dir/steam/library.py" "$sandbox" "$@"
      ;;
    mount | unmount)
      steam_drive "$1"
      ;;
    *)
      [ -S "$sandbox/r/steam.sock" ] || die "no fake Steam: start the sandbox with --with-system-fakes"
      in_sandbox python3 "$fakes_dir/steam/api.py" ctl "$sandbox/r/steam.sock" "$@"
      ;;
    esac
    ;;
  switch)
    shift
    # `next KIND`: how the card's next Switch ends (fakes/switch_run.py).
    if [ "${1:-}" = next ]; then
      case ${2:-} in ok | units | fail) echo "$2" >"$sandbox/switch-run.mode" ;; *) die "fake switch next ok|units|fail" ;; esac
      return
    fi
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
