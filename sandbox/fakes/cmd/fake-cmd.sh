# isla-sandbox fake: the `fake` command that drives the system fakes (system.sh starts them).
# sandbox, fakes_dir, die, need_sandbox, in_sandbox and cmd_* are globals of isla-sandbox.sh and its lib/.
# shellcheck shell=bash disable=SC2154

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
