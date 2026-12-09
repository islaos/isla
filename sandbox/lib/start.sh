# isla-sandbox start: parse its options, lay out the sandbox dir and its
# environment, then bring up its namespace (namespace/), the buses,
# Hyprland, input and Quickshell.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

# Sets start_config, the start_with_* switches and start_extra (environment
# entries).
parse_start_args() {
  start_config="" start_logins=0 start_spotify=0 start_extra=()
  start_with_fakes=0 start_with_audio=0 start_with_slow_cpu=0 start_real_paseo=0 start_real_mail=0 start_qml_debug=""
  while [ $# -gt 0 ]; do
    case $1 in
    --with-logins) start_logins=1 ;;
    --with-system-fakes) start_with_fakes=1 ;;
    # Its RTKit requests must reach a fake bus, never the host's RTKit.
    --with-audio) start_with_audio=1 start_with_fakes=1 ;;
    --slow-cpu) start_with_slow_cpu=1 ;;
    --with-real-paseo) start_real_paseo=1 ;;
    --with-real-mail) start_real_mail=1 ;;
    --with-spotify-login)
      start_spotify=1
      start_extra+=("ISLA_SPOTIFY_NO_REFRESH=1")
      ;;
    --devtools)
      [ $# -ge 2 ] || die "--devtools needs a port"
      start_extra+=("QTWEBENGINE_REMOTE_DEBUGGING=127.0.0.1:$2")
      shift
      ;;
    # Quickshell's QML debugger, for qmlprofiler (tools/perf/binding-rate.sh).
    --qml-debug)
      [[ ${2:-} =~ ^[0-9]+$ ]] || die "--qml-debug needs a port"
      start_qml_debug=$2
      shift
      ;;
    --env)
      [[ ${2:-} == ?*=* ]] || die "--env needs KEY=VALUE"
      start_extra+=("$2")
      shift
      ;;
    -*) die "unknown option $1" ;;
    *)
      [ -z "$start_config" ] || die "one CONFIG_DIR only"
      start_config=$1
      ;;
    esac
    shift
  done
  [ -n "$start_config" ] || die "usage: $prog start CONFIG_DIR [--with-logins] [--with-spotify-login] [--with-system-fakes] [--with-audio] [--slow-cpu] [--with-real-paseo] [--with-real-mail] [--devtools PORT] [--qml-debug PORT] [--env K=V]"
  start_config=$(realpath "$start_config")
  [ -f "$start_config/shell.qml" ] || die "$start_config has no shell.qml"
}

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

# The sandbox environment, NUL separated, on stdout.
write_env() {
  local k dir=$sandbox
  # The service's GPU pins (NVIDIA's EGL vendor and Vulkan ICD) would
  # leave the sandbox, which renders on another card, with no driver. Its
  # spell checking dictionaries give way to the checkout's (default.nix).
  # The bus and audio addresses and config dirs are the sandbox's own or
  # the defaults (which resolve inside the sandbox's XDG dirs).
  service_env | grep -zvE '^(WAYLAND_DISPLAY|DISPLAY|HYPRLAND_INSTANCE_SIGNATURE|DBUS_(SESSION|SYSTEM)_BUS_ADDRESS|XDG_RUNTIME_DIR|SSH_AUTH_SOCK|XDG_(CONFIG|STATE|CACHE|DATA)_HOME|XDG_(PICTURES|VIDEOS)_DIR|__EGL_VENDOR_LIBRARY_FILENAMES|VK_DRIVER_FILES|QTWEBENGINE_DICTIONARIES_PATH|PIPEWIRE_(REMOTE|RUNTIME_DIR|CONFIG_DIR|STATE_DIR)|PULSE_(SERVER|RUNTIME_PATH)|WIREPLUMBER_CONFIG_DIR|ISLA_SWITCH_COMMAND)='
  [ -z "${ISLA_SANDBOX_DICTIONARIES:-}" ] ||
    printf '%s\0' "QTWEBENGINE_DICTIONARIES_PATH=$ISLA_SANDBOX_DICTIONARIES"
  # The System glance's sampler never reads the host's GPU (NVML) here:
  # its GPU tile hides, as on a host without one. The VPN (its link
  # monitor too), brightness and keyring (the Wallhaven and Steam API keys)
  # drive fakes (fakes/), never the desk's tunnel, monitors or secrets. The
  # caller's ISLA_* and --env come after and win: ISLA_SYSTEM_GPU=1 shows
  # the GPU (with ISLA_SYSTEM_FAKE=1, the fake one). The camera watch looks
  # at the sandbox's stand-in devices (fakes/inuse.sh), never the host's.
  printf '%s\0' "ISLA_SYSTEM_GPU=0" "ISLA_NORDVPN=$fakes_dir/fake-nordvpn.sh" "ISLA_NORDVPN_IP=$fakes_dir/fake-nordvpn.sh" \
    "ISLA_PRITUNL=$fakes_dir/fake-pritunl.sh" \
    "ISLA_DDCUTIL=$fakes_dir/fake-ddcutil.sh" "ISLA_SYSTEM_VIDEO_DIR=$dir/cameras" "ISLA_SECRET_TOOL=$fakes_dir/fake-secret-tool.sh"
  # The Workshop's Get and "Open the Workshop in Steam" run the fake
  # xdg-open (tools/open/fake-xdg-open.sh), which only logs its arguments to
  # $DIR/fakes/xdg-open.log: nothing opens Steam or a browser.
  printf '%s\0' "ISLA_XDG_OPEN=$fakes_dir/fake-xdg-open.sh"
  # Shots and recordings (Capture, Annotate's Done, the recorder)
  # land in the sandbox's own folders, never the shared $HOME's; --env
  # comes after and may point them elsewhere.
  printf '%s\0' "XDG_PICTURES_DIR=$dir/pictures" "XDG_VIDEOS_DIR=$dir/videos"
  # The NixOS card's Switch runs the fake switch (fakes/switch_run.py),
  # never the host's: the live service's command is dropped above, and
  # switch.sh refuses any command outside the sandbox's directory.
  printf '%s\0' "ISLA_SWITCH_COMMAND=$dir/fake-switch"
  # The screen recorder records with the fake (fakes/fake-gsr.sh, an
  # ffmpeg test pattern; the namespace has no KMS capture to give
  # gpu-screen-recorder). `--env ISLA_GSR=` tries the real recorder. It
  # encodes on the iGPU with the package's iHD driver (default.nix).
  printf '%s\0' "ISLA_GSR=$fakes_dir/fake-gsr.sh" "ISLA_FAKE_GSR_FFMPEG=$(command -v ffmpeg)" \
    "ISLA_FAKE_GSR_LIBVA=${ISLA_SANDBOX_LIBVA:-}"
  # Tailscale reads the fake tailscaled (fakes/tailscaled.py), Wallhaven
  # the fake site (fakes/wallhaven.py), the Workshop and Settings > Games
  # the fake Steam (fakes/steam/: its Web API and previews, its library
  # tree under $DIR, the running games fixture) with the fakes; without
  # them isla-system finds no socket, Steam root or fixture inside the
  # sandbox and never falls back to the host's tailscaled, wallhaven.cc,
  # Steam, Steam folder or processes.
  [ "$start_with_fakes" = 0 ] ||
    printf '%s\0' "ISLA_TAILSCALE_SOCKET=$dir/r/tailscaled.sock" "ISLA_WALLHAVEN_SOCKET=$dir/r/wallhaven.sock" \
      "ISLA_STEAM_SOCKET=$dir/r/steam.sock" "ISLA_STEAM_ROOT=$dir/steam" \
      "ISLA_GAMES_RUNNING=$dir/games-running.json"
  # Isla Files' Google Drive runs the fake rclone (tools/drive/, through
  # $DIR/fake-rclone): two fake accounts in $DIR/drive, seeded at start,
  # never the host's rclone.conf or Google. Before the caller's ISLA_*.
  printf '%s\0' "ISLA_RCLONE=$dir/fake-rclone" "ISLA_FAKE_DRIVE=$dir/drive"
  # Packed backups run the real restic on local repositories in
  # $DIR/restic (never the account's Drive), with the test password in
  # $DIR/restic-password; FUSE cannot mount in the namespace, so the
  # core restores the latest snapshots where it would mount
  # (ISLA_RESTIC_MOUNT_FAKE; docs/sandbox.md, "Google Drive").
  printf '%s\0' "ISLA_RESTIC=$(resolve restic)" "ISLA_RESTIC_LOCAL=$dir/restic" \
    "ISLA_RESTIC_PASSWORD_FILE=$dir/restic-password" "ISLA_RESTIC_MOUNT_FAKE=1"
  while IFS= read -r -d '' k; do
    if [[ $k == ISLA_* && $k != ISLA_SANDBOX* && $k != ISLA_QS=* ]]; then
      printf '%s\0' "$k"
    fi
  done < <(env -0)
  [ ${#start_extra[@]} -eq 0 ] || printf '%s\0' "${start_extra[@]}"
  # The Paseo daemon listens on loopback, which the sandbox shares: only
  # --with-real-paseo lets the glance reach it (and answer real agents).
  [ "$start_real_paseo" = 1 ] || printf '%s\0' "ISLA_PASEO_FAKE=1"
  # Mail never reaches a real mailbox from the sandbox: the helper answers
  # from its fixture (ISLA_MAIL_FAKE=1) unless --with-real-mail.
  [ "$start_real_mail" = 1 ] || printf '%s\0' "ISLA_MAIL_FAKE=1"
  # libdbus, sd-bus, GDBus, Qt D-Bus and zbus take the system bus from
  # this variable: the fakes' bus, or without them a dead socket, so
  # nothing the sandbox runs (Quickshell's PowerProfiles, UPower and BlueZ,
  # isla-system's session actions and holds) finds a system bus. In the
  # namespace /run/dbus leads to the same place, for whatever ignores or
  # drops the variable. With the fakes, isla-system's polkit agent runs the
  # fake helper they wrote.
  if [ "$start_with_fakes" = 1 ]; then
    printf '%s\0' "DBUS_SYSTEM_BUS_ADDRESS=unix:path=$dir/r/system_bus_socket" "ISLA_POLKIT_HELPER=$dir/polkit-helper"
  else
    printf '%s\0' "DBUS_SYSTEM_BUS_ADDRESS=unix:path=$dir/r/no_system_bus"
  fi
  [ "$start_with_audio" = 0 ] ||
    printf '%s\0' "PIPEWIRE_CONFIG_DIR=$dir/audio/pipewire" "WIREPLUMBER_CONFIG_DIR=$dir/audio/wireplumber"
  printf '%s\0' \
    "XDG_RUNTIME_DIR=$dir/r" \
    "DBUS_SESSION_BUS_ADDRESS=unix:path=$dir/r/bus" \
    "XDG_CONFIG_HOME=$dir/config" \
    "XDG_STATE_HOME=$dir/state" \
    "XDG_CACHE_HOME=$dir/cache" \
    "XDG_DATA_HOME=$dir/data" \
    "XDG_CURRENT_DESKTOP=Hyprland" \
    "XDG_SESSION_TYPE=wayland" \
    "ISLA_SANDBOX_OWNED=$dir"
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
