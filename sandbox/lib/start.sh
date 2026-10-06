# isla-sandbox start: parse its options, lay out the sandbox dir and its
# environment, then bring up the bus, Hyprland, input and Quickshell.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

# Sets start_config, start_logins, start_spotify and start_extra (environment
# entries).
parse_start_args() {
  start_config="" start_logins=0 start_spotify=0 start_extra=()
  while [ $# -gt 0 ]; do
    case $1 in
    --with-logins) start_logins=1 ;;
    --with-spotify-login)
      start_spotify=1
      start_extra+=("ISLA_SPOTIFY_NO_REFRESH=1")
      ;;
    --devtools)
      [ $# -ge 2 ] || die "--devtools needs a port"
      start_extra+=("QTWEBENGINE_REMOTE_DEBUGGING=127.0.0.1:$2")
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
  [ -n "$start_config" ] || die "usage: $prog start CONFIG_DIR [--with-logins] [--with-spotify-login] [--devtools PORT] [--env K=V]"
  start_config=$(realpath "$start_config")
  [ -f "$start_config/shell.qml" ] || die "$start_config has no shell.qml"
}

# A fresh sandbox dir; $1 is the quickshell binary.
make_sandbox_dir() {
  # Short path: Hyprland's socket path must fit in sun_path (108 bytes).
  sandbox=$(mktemp -d /tmp/isla-XXXXXX)
  mkdir -m 700 "$sandbox/r"
  mkdir -p "$sandbox/config" "$sandbox/state" "$sandbox/cache" "$sandbox/data"
  echo "$start_config" >"$sandbox/configdir"
  echo "$1" >"$sandbox/quickshell"
}

# The sandbox environment, NUL separated, on stdout.
write_env() {
  local k dir=$sandbox
  # The service's GPU pins (NVIDIA's EGL vendor and Vulkan ICD) would
  # leave the sandbox, which renders on another card, with no driver. Its
  # spell checking dictionaries give way to the checkout's (default.nix).
  service_env | grep -zvE '^(WAYLAND_DISPLAY|DISPLAY|HYPRLAND_INSTANCE_SIGNATURE|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SSH_AUTH_SOCK|XDG_(CONFIG|STATE|CACHE|DATA)_HOME|__EGL_VENDOR_LIBRARY_FILENAMES|VK_DRIVER_FILES|QTWEBENGINE_DICTIONARIES_PATH)='
  [ -z "${ISLA_SANDBOX_DICTIONARIES:-}" ] ||
    printf '%s\0' "QTWEBENGINE_DICTIONARIES_PATH=$ISLA_SANDBOX_DICTIONARIES"
  while IFS= read -r -d '' k; do
    if [[ $k == ISLA_* && $k != ISLA_SANDBOX* && $k != ISLA_QS=* ]]; then
      printf '%s\0' "$k"
    fi
  done < <(env -0)
  [ ${#start_extra[@]} -eq 0 ] || printf '%s\0' "${start_extra[@]}"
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

start_quickshell() {
  in_sandbox setsid "$(cat "$sandbox/quickshell")" -p "$(cat "$sandbox/configdir")" \
    >>"$sandbox/quickshell.log" 2>&1 </dev/null &
  for _ in $(seq 150); do
    sb_quickshell ipc show >/dev/null 2>&1 && return 0
    sleep 0.2
  done
  echo "$prog: quickshell is not answering IPC yet, see $sandbox/quickshell.log" >&2
}

cmd_start() {
  local qs card
  parse_start_args "$@"
  refuse_real_input
  # ISLA_SANDBOX_QUICKSHELL tries another build, e.g. this checkout's
  # `nix build .#quickshell-webengine` result/bin/quickshell.
  qs=${ISLA_SANDBOX_QUICKSHELL:-$(service_quickshell)}
  [ -n "$qs" ] || qs=$(command -v quickshell) || die "quickshell not found"
  [ -x "$qs" ] || die "$qs is not executable"
  # A store path, which stop and restart match running processes against.
  qs=$(realpath "$qs")
  card=$(pick_drm_card)
  make_sandbox_dir "$qs"
  # The look always; logins only when asked.
  copy_look
  if [ "$start_logins" = 1 ]; then
    copy_logins
  fi
  if [ "$start_spotify" = 1 ]; then
    copy_spotify_login
  fi
  write_env >"$sandbox/env"
  start_session_bus
  start_hyprland "$card"
  add_monitors
  start_input_helper
  start_quickshell
  # Hyprland's own banners (no start-hyprland, .conf format) cover DP-2.
  in_sandbox hyprctl dismissnotify -1 >/dev/null
  print_env
}
