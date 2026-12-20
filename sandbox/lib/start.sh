# isla-sandbox start: lay out the sandbox dir, then bring up its
# namespace (namespace/), the buses,
# Hyprland, input and Quickshell.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

# A fresh sandbox dir; $1 is the quickshell binary.
make_sandbox_dir() {
  # Short path: Hyprland's socket path must fit in sun_path (108 bytes).
  sandbox=$(mktemp -d /tmp/isla-XXXXXX)
  mkdir -m 700 "$sandbox/r"
  mkdir -p "$sandbox/config" "$sandbox/state" "$sandbox/cache" "$sandbox/data" "$sandbox/cameras" "$sandbox/pictures" "$sandbox/videos"
  echo "$start_config" >"$sandbox/configdir"
  echo "$1" >"$sandbox/quickshell"
  # The NixOS card's Switch runs this (ISLA_SWITCH_COMMAND, write_env):
  # the fake switch, with the python that has dbus for its polkit request.
  printf '#!/bin/sh\nexec %s %s "$@"\n' "$(resolve python3)" "$fakes_dir/switch_run.py" >"$sandbox/fake-switch"
  chmod 700 "$sandbox/fake-switch"
  # Isla Files' Google Drive runs this (ISLA_RCLONE, write_env): the fake
  # rclone on its state in $DIR/drive, which also answers `ctl` from the
  # host (docs/sandbox.md, "Google Drive"). Seeded with two accounts.
  printf '#!/bin/sh\nISLA_FAKE_DRIVE=%s\nexport ISLA_FAKE_DRIVE\nexec %s %s "$@"\n' \
    "$sandbox/drive" "$(resolve python3)" "$fakes_dir/drive/fake_rclone.py" >"$sandbox/fake-rclone"
  chmod 700 "$sandbox/fake-rclone"
  "$sandbox/fake-rclone" ctl reset
  # Packed backups (write_env): restic's repositories are local folders,
  # $DIR/restic/<account>, with a random test password of their own.
  mkdir -m 700 "$sandbox/restic"
  (umask 077 && head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n' >"$sandbox/restic-password")
}

# Under the CPU cap when the sandbox was started with --slow-cpu (cpu.sh),
# with the QML debugger open with --qml-debug.
start_quickshell() {
  local run=in_sandbox debug=() netns=()
  [ ! -f "$sandbox/slow-cpu" ] || run=slow_cpu_run
  if [ -f "$sandbox/qml-debug" ]; then
    debug=(--debug "$(cat "$sandbox/qml-debug")")
    # The debugger listens on every interface (Quickshell names no host)
    # and the sandbox shares the host's network: Quickshell runs in a
    # network namespace of its own with only loopback up, in a user
    # namespace nested in the sandbox's (which may create one), its
    # capabilities dropped before Quickshell starts. Its Wayland, D-Bus and
    # helper sockets are files and still reach it; the network does not
    # (weather, LRCLIB). qmlprofiler joins it (tools/perf/binding-rate.sh).
    # shellcheck disable=SC2016 # expanded by the inner bash
    netns=("$(resolve unshare)" --user --map-current-user --keep-caps --net
      "$(resolve bash)" -c '"$0" link set lo up && exec "$1" --inh-caps=-all --ambient-caps=-all -- "${@:2}"'
      "$(resolve ip)" "$(resolve setpriv)")
  fi
  "$run" setsid "${netns[@]}" "$(cat "$sandbox/quickshell")" -p "$(cat "$sandbox/configdir")" "${debug[@]}" \
    >>"$sandbox/quickshell.log" 2>&1 </dev/null &
  for _ in $(seq 150); do
    sb_quickshell ipc show >/dev/null 2>&1 && return 0
    sleep 0.2
  done
  echo "$prog: quickshell is not answering IPC yet, see $sandbox/quickshell.log" >&2
}

cmd_start() {
  local qs card slow=""
  parse_start_args "$@"
  if [ "$start_with_slow_cpu" = 1 ]; then
    slow=$(slow_cpu_plan) || exit 1
    echo "$prog: slow CPU: Quickshell on CPUs ${slow% *}, quota ${slow#* }% of one CPU" >&2
  fi
  # ISLA_SANDBOX_QUICKSHELL tries another build, e.g. this checkout's
  # `nix build .#quickshell-webengine` result/bin/quickshell.
  qs=${ISLA_SANDBOX_QUICKSHELL:-$(service_quickshell)}
  [ -n "$qs" ] || qs=$(command -v quickshell) || die "quickshell not found"
  [ -x "$qs" ] || die "$qs is not executable"
  # A store path, which stop and restart match running processes against.
  qs=$(realpath "$qs")
  card=$(pick_drm_card)
  make_sandbox_dir "$qs"
  # A start that fails or is interrupted from here on stops what it began.
  trap start_failed EXIT
  trap 'exit 130' INT TERM
  # The look always; logins only when asked.
  copy_look
  if [ "$start_logins" = 1 ]; then
    copy_logins
  fi
  if [ "$start_spotify" = 1 ]; then
    copy_spotify_login
  fi
  write_env >"$sandbox/env"
  [ -z "$slow" ] || echo "$slow" >"$sandbox/slow-cpu"
  [ -z "$start_qml_debug" ] || echo "$start_qml_debug" >"$sandbox/qml-debug"
  start_namespace
  start_session_bus
  if [ "$start_with_fakes" = 1 ]; then
    start_system_fakes
  fi
  if [ "$start_with_audio" = 1 ]; then
    start_audio
  fi
  start_hyprland "$card"
  add_monitors
  start_input_helper
  start_quickshell
  # Hyprland's own banners (no start-hyprland, .conf format) cover DP-2.
  in_sandbox hyprctl dismissnotify -1 >/dev/null
  trap - EXIT INT TERM
  print_env
}

start_failed() {
  echo "$prog: start failed, stopping $sandbox" >&2
  if [ -f "$sandbox/env" ]; then
    cmd_stop
  else
    rm -rf "$sandbox"
  fi
}
