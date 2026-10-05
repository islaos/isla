#!/usr/bin/env bash
# isla-sandbox: run an Isla config in its own headless Hyprland, so it can be
# tested (screenshots, pointer, IPC, notifications) without touching the live
# session. See `isla-sandbox help`.
set -euo pipefail

prog=isla-sandbox
uid=$(id -u)
user_rt=/run/user/$uid
user_bus=unix:path=$user_rt/bus
user_config=$HOME/.config
user_state=$HOME/.local/state
user_data=$HOME/.local/share

die() {
  echo "$prog: $*" >&2
  exit 1
}

usage() {
  cat <<EOF
usage: $prog [-s DIR] COMMAND [ARGS]

Runs an Isla config (Quickshell, the same binary and environment as the
user's quickshell service) inside a headless Hyprland with two virtual
monitors, DP-2 2560x1440 at 0,0 and DP-4 1920x1080 at 2560,0, on its own
D-Bus session bus and its own XDG dirs under DIR (/tmp/isla-XXXXXX).
Nothing shows on the real screens and no real input reaches it.

Commands:
  start CONFIG_DIR [OPTIONS]
                         start a sandbox; prints export lines to eval
      --with-logins      copy the WhatsApp/Slack web profiles and the
                         Spotify token and client id into the sandbox
      --devtools PORT    QtWebEngine remote debugging on 127.0.0.1:PORT
      --env KEY=VALUE    extra environment for Quickshell (repeatable;
                         ISLA_* variables of the caller pass on their own)
  stop                   stop the sandbox, kill what it started, remove DIR
  list                   list running sandboxes
  env                    print the export lines again
  run CMD [ARGS]         run CMD inside the sandbox (bus, display, dirs)
  qs ARGS                quickshell -p CONFIG_DIR ARGS, e.g.
                         qs ipc call isla toggleLauncher
  restart                restart Quickshell (after editing the QML)
  hyprctl ARGS           hyprctl against the sandbox compositor
  notify ARGS            notify-send ARGS on the sandbox bus
  shot MONITOR [GEOM] FILE
                         grim of MONITOR, or of GEOM "x,y wxh" relative to
                         that monitor's top left corner
  move X Y               put the pointer at layout coordinates X,Y
                         (DP-4 starts at x 2560); hover follows
  click [BUTTON]         click left (default), right, middle, back or
                         forward (the side buttons)
  press|release [BUTTON] hold or let go of a button (drags)
  hold [MODS]            keep modifiers down for the clicks and drags that
                         follow: ctrl, ctrl+shift; none (default) lets go
  scroll DY              scroll DY wheel steps, positive is down
  key COMBO              tap a key: Return, Escape, ctrl+a, super
  type TEXT              type ASCII TEXT on the virtual keyboard
  log                    print the Quickshell log path

The sandbox is picked with -s DIR or \$ISLA_SANDBOX (set by the export
lines). ISLA_SANDBOX_DRM_DEVICE forces the DRM card the compositor renders
with (default: a card with no connected monitor).
EOF
}

sandbox=${ISLA_SANDBOX:-}
if [ "${1:-}" = -s ]; then
  [ $# -ge 2 ] || die "-s needs a directory"
  sandbox=$2
  shift 2
fi

need_sandbox() {
  [ -n "$sandbox" ] || die "no sandbox: pass -s DIR or set ISLA_SANDBOX"
  [ -f "$sandbox/env" ] || die "$sandbox is not a sandbox (no env file)"
}

# Absolute path from this script's PATH, so tools given to the package
# still resolve under the sandbox's own PATH (the service's).
resolve() {
  type -P "$1" 2>/dev/null || echo "$1"
}

# Run a command with exactly the sandbox environment.
in_sandbox() {
  local vars cmd
  mapfile -d '' vars <"$sandbox/env"
  cmd=$(resolve "$1")
  shift
  env -i "${vars[@]}" "$cmd" "$@"
}

sb_quickshell() {
  in_sandbox "$(cat "$sandbox/quickshell")" -p "$(cat "$sandbox/configdir")" "$@"
}

# Everything the sandbox starts carries ISLA_SANDBOX_OWNED=<dir>; the
# export lines do not set it, so a shell that sourced them is never matched.
owned_pids() {
  local env_file pid
  for env_file in /proc/[0-9]*/environ; do
    pid=${env_file#/proc/}
    pid=${pid%/environ}
    [ "$pid" = $$ ] && continue
    [ -O "/proc/$pid" ] || continue
    if { tr '\0' '\n' <"$env_file"; } 2>/dev/null | grep -qxF "ISLA_SANDBOX_OWNED=$1"; then
      echo "$pid"
    fi
  done
}

sandbox_var() {
  tr '\0' '\n' <"$sandbox/env" | sed -n "s|^$1=||p"
}

print_env() {
  local k
  printf 'export ISLA_SANDBOX=%q\n' "$sandbox"
  for k in XDG_RUNTIME_DIR WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS \
    XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME; do
    printf 'export %s=%q\n' "$k" "$(sandbox_var "$k")"
  done
  printf 'export ISLA_QS=%q\n' "$(cat "$sandbox/quickshell") -p $(cat "$sandbox/configdir")"
  echo "unset DISPLAY"
}

# A DRM card none of whose connectors has a monitor: the compositor needs a
# GPU to allocate buffers, and on such a card it lights nothing.
pick_drm_card() {
  local card name status free
  if [ -n "${ISLA_SANDBOX_DRM_DEVICE:-}" ]; then
    echo "$ISLA_SANDBOX_DRM_DEVICE"
    return
  fi
  for card in /sys/class/drm/card[0-9]*; do
    name=${card##*/}
    [[ $name =~ ^card[0-9]+$ ]] || continue
    [ -w "/dev/dri/$name" ] || continue
    free=1
    for status in "$card/$name"-*/status; do
      [ -e "$status" ] || continue
      [ "$(cat "$status")" = disconnected ] || free=0
    done
    if [ "$free" = 1 ]; then
      echo "/dev/dri/$name"
      return
    fi
  done
  die "no DRM card without a connected monitor; set ISLA_SANDBOX_DRM_DEVICE (a vkms card from 'modprobe vkms' works)"
}

user_busctl() {
  env -i XDG_RUNTIME_DIR="$user_rt" DBUS_SESSION_BUS_ADDRESS="$user_bus" \
    "$(resolve busctl)" --user --json=short get-property org.freedesktop.systemd1 "$@"
}

# The environment systemd gives the quickshell service: the manager's
# environment, then the unit's Environment= (its PATH).
service_env() {
  user_busctl /org/freedesktop/systemd1 org.freedesktop.systemd1.Manager Environment |
    jq -j '.data[] | ., "\u0000"'
  user_busctl /org/freedesktop/systemd1/unit/quickshell_2eservice \
    org.freedesktop.systemd1.Service Environment | jq -j '.data[] | ., "\u0000"'
}

service_quickshell() {
  user_busctl /org/freedesktop/systemd1/unit/quickshell_2eservice \
    org.freedesktop.systemd1.Service ExecStart | jq -r '.data[0][0] // empty'
}

write_hyprland_conf() {
  cat >"$1" <<'EOF'
# isla-sandbox compositor: two headless monitors laid out like the desk.
monitor = DP-2, 2560x1440@60, 0x0, 1
monitor = DP-4, 1920x1080@60, 2560x0, 1
monitor = , preferred, auto, 1
exec-once = hyprctl setcursor Adwaita 24

# Its log, $XDG_RUNTIME_DIR/hypr/<signature>/hyprland.log
debug {
    disable_logs = false
}

input {
    follow_mouse = 2
}

general {
    gaps_in = 5
    gaps_out = 12
    border_size = 2
    layout = dwindle
}

decoration {
    rounding = 12
}

misc {
    disable_hyprland_logo = true
    disable_splash_rendering = true
    background_color = rgb(5b6170)
}

ecosystem {
    no_update_news = true
    no_donation_nag = true
}

xwayland {
    enabled = false
}

# Same as the real config: the island animates itself.
layerrule = match:namespace ^isla$, no_anim on
EOF
}

# Copy (never share: two QtWebEngine processes on one profile corrupt it)
# a file or directory from the real XDG dirs into the sandbox.
copy_in() {
  local from=$1 to=$2
  [ -e "$from" ] || return 0
  mkdir -p "$(dirname "$to")"
  cp -rL "$from" "$to"
  chmod -R u+w "$to"
}

start_quickshell() {
  in_sandbox setsid "$(cat "$sandbox/quickshell")" -p "$(cat "$sandbox/configdir")" \
    >>"$sandbox/quickshell.log" 2>&1 </dev/null &
  local i
  for i in $(seq 150); do
    sb_quickshell ipc show >/dev/null 2>&1 && return 0
    sleep 0.2
  done
  echo "$prog: quickshell is not answering IPC yet, see $sandbox/quickshell.log" >&2
}

cmd_start() {
  local config="" logins=0 extra=() qs card dir rt bus sig="" display="" i k vars
  while [ $# -gt 0 ]; do
    case $1 in
    --with-logins) logins=1 ;;
    --devtools)
      [ $# -ge 2 ] || die "--devtools needs a port"
      extra+=("QTWEBENGINE_REMOTE_DEBUGGING=127.0.0.1:$2")
      shift
      ;;
    --env)
      [[ ${2:-} == ?*=* ]] || die "--env needs KEY=VALUE"
      extra+=("$2")
      shift
      ;;
    -*) die "unknown option $1" ;;
    *)
      [ -z "$config" ] || die "one CONFIG_DIR only"
      config=$1
      ;;
    esac
    shift
  done
  [ -n "$config" ] || die "usage: $prog start CONFIG_DIR [--with-logins] [--devtools PORT] [--env K=V]"
  config=$(realpath "$config")
  [ -f "$config/shell.qml" ] || die "$config has no shell.qml"

  # The compositor opens input devices through a no-op seat; it must not
  # be able to read the real keyboard and mouse. Joysticks are fine (game
  # pads get a uaccess ACL): the compositor's libinput ignores them.
  for i in /dev/input/event*; do
    if [ -r "$i" ] && ! udevadm info -q property -n "$i" 2>/dev/null | grep -qx 'ID_INPUT_JOYSTICK=1'; then
      die "$i is readable by $(id -un); the sandbox would receive the real input"
    fi
  done

  qs=$(service_quickshell)
  [ -n "$qs" ] || qs=$(command -v quickshell) || die "quickshell not found"
  card=$(pick_drm_card)

  # Short path: Hyprland's socket path must fit in sun_path (108 bytes).
  dir=$(mktemp -d /tmp/isla-XXXXXX)
  sandbox=$dir
  rt=$dir/r
  bus=unix:path=$rt/bus
  mkdir -m 700 "$rt"
  mkdir -p "$dir/config" "$dir/state" "$dir/cache" "$dir/data"
  echo "$config" >"$dir/configdir"
  echo "$qs" >"$dir/quickshell"

  # The theme and the look the island reads; logins only when asked.
  for k in isla/colors.json isla/weather.json fontconfig gtk-3.0/settings.ini gtk-4.0/settings.ini; do
    copy_in "$user_config/$k" "$dir/config/$k"
  done
  if [ "$logins" = 1 ]; then
    copy_in "$user_data/isla/whatsapp" "$dir/data/isla/whatsapp"
    copy_in "$user_data/isla/slack" "$dir/data/isla/slack"
    copy_in "$user_state/isla/spotify-token.json" "$dir/state/isla/spotify-token.json"
    copy_in "$user_config/isla/spotify.json" "$dir/config/isla/spotify.json"
    # Chromium's profile locks belong to the live copy.
    find "$dir/data/isla" \( -name 'Singleton*' -o -name lockfile \) -delete 2>/dev/null || true
  fi

  {
    # The service's GPU pins (NVIDIA's EGL vendor and Vulkan ICD) would
    # leave the sandbox, which renders on another card, with no driver.
    service_env | grep -zvE '^(WAYLAND_DISPLAY|DISPLAY|HYPRLAND_INSTANCE_SIGNATURE|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SSH_AUTH_SOCK|XDG_(CONFIG|STATE|CACHE|DATA)_HOME|__EGL_VENDOR_LIBRARY_FILENAMES|VK_DRIVER_FILES)='
    while IFS= read -r -d '' k; do
      if [[ $k == ISLA_* && $k != ISLA_SANDBOX* && $k != ISLA_QS=* ]]; then
        printf '%s\0' "$k"
      fi
    done < <(env -0)
    [ ${#extra[@]} -eq 0 ] || printf '%s\0' "${extra[@]}"
    printf '%s\0' \
      "XDG_RUNTIME_DIR=$rt" \
      "DBUS_SESSION_BUS_ADDRESS=$bus" \
      "XDG_CONFIG_HOME=$dir/config" \
      "XDG_STATE_HOME=$dir/state" \
      "XDG_CACHE_HOME=$dir/cache" \
      "XDG_DATA_HOME=$dir/data" \
      "XDG_CURRENT_DESKTOP=Hyprland" \
      "XDG_SESSION_TYPE=wayland" \
      "ISLA_SANDBOX_OWNED=$dir"
  } >"$dir/env"

  # Private session bus; services it activates inherit the sandbox env.
  in_sandbox setsid dbus-daemon --session --address="$bus" --nofork --nopidfile \
    >"$dir/dbus.log" 2>&1 </dev/null &

  # Headless Hyprland: DRM on a monitorless card only for buffers, a no-op
  # seat (no logind session, so no VT and no input devices), and no export
  # of its variables to systemd or D-Bus.
  write_hyprland_conf "$dir/hyprland.conf"
  mapfile -d '' vars <"$dir/env"
  (cd "$dir" && exec env -i "${vars[@]}" \
    LIBSEAT_BACKEND=noop AQ_DRM_DEVICES="$card" \
    HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_CRASHREPORTER=1 \
    "$(resolve setsid)" "$(resolve Hyprland)" --config "$dir/hyprland.conf" \
    >"$dir/hyprland.log" 2>&1 </dev/null) &

  for i in $(seq 100); do
    sig=$(find "$rt/hypr" -mindepth 2 -maxdepth 2 -name .socket.sock -printf '%h\n' 2>/dev/null | head -n1 || true)
    display=$(find "$rt" -maxdepth 1 -name 'wayland-*' ! -name '*.lock' -printf '%f\n' 2>/dev/null | head -n1 || true)
    [ -n "$sig" ] && [ -n "$display" ] && break
    grep -qE 'Critical error|terminate called' "$dir/hyprland.log" 2>/dev/null && break
    sleep 0.1
  done
  if [ -z "$sig" ] || [ -z "$display" ]; then
    tail -n 20 "$dir/hyprland.log" >&2 || true
    cmd_stop
    die "Hyprland did not come up, log above"
  fi
  printf '%s\0' "WAYLAND_DISPLAY=$display" "HYPRLAND_INSTANCE_SIGNATURE=${sig##*/}" >>"$dir/env"

  in_sandbox hyprctl output create headless DP-2 >/dev/null
  in_sandbox hyprctl output create headless DP-4 >/dev/null
  in_sandbox dbus-update-activation-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP

  # A pointer and a keyboard that stay plugged in, so the seat keeps both
  # capabilities (see input.c); commands go in and replies come out of
  # two FIFOs, opened read-write so neither end blocks.
  mkfifo "$dir/input.in" "$dir/input.out"
  in_sandbox setsid "$(resolve isla-sandbox-input)" <>"$dir/input.in" 1<>"$dir/input.out" 2>"$dir/input.log" &

  start_quickshell
  # Hyprland's own banners (no start-hyprland, .conf format) cover DP-2.
  in_sandbox hyprctl dismissnotify -1 >/dev/null
  print_env
}

kill_owned() {
  local pids i
  for i in $(seq 50); do
    pids=$(owned_pids "$1")
    [ -z "$pids" ] && return 0
    # shellcheck disable=SC2086
    kill $pids 2>/dev/null || true
    sleep 0.1
  done
  pids=$(owned_pids "$1")
  # shellcheck disable=SC2086
  [ -z "$pids" ] || kill -9 $pids 2>/dev/null || true
}

cmd_stop() {
  need_sandbox
  [[ $sandbox == /tmp/isla-* && -O $sandbox ]] || die "refusing to stop $sandbox"
  # Quickshell first, so it exits with its compositor still up.
  pkill -TERM -f "^$(cat "$sandbox/quickshell") -p $(cat "$sandbox/configdir")\$" 2>/dev/null || true
  kill_owned "$sandbox"
  rm -rf "$sandbox"
}

cmd_restart() {
  need_sandbox
  local pid
  for pid in $(owned_pids "$sandbox"); do
    if [ "$(readlink "/proc/$pid/exe" 2>/dev/null)" = "$(dirname "$(cat "$sandbox/quickshell")")/.quickshell-wrapped" ]; then
      kill "$pid" 2>/dev/null || true
    fi
  done
  sleep 0.5
  start_quickshell
}

cmd_shot() {
  need_sandbox
  local monitor file geom="" m mx my
  case $# in
  2) monitor=$1 file=$2 ;;
  3) monitor=$1 geom=$2 file=$3 ;;
  *) die "usage: $prog shot MONITOR [\"x,y wxh\"] FILE" ;;
  esac
  if [ -z "$geom" ]; then
    in_sandbox grim -o "$monitor" "$file"
    return
  fi
  m=$(in_sandbox hyprctl monitors -j | jq -r --arg n "$monitor" '.[] | select(.name == $n) | "\(.x) \(.y)"')
  [ -n "$m" ] || die "no monitor $monitor"
  mx=${m% *} my=${m#* }
  [[ $geom =~ ^(-?[0-9]+),(-?[0-9]+)\ ([0-9]+)x([0-9]+)$ ]] || die "geometry is \"x,y wxh\""
  in_sandbox grim -g "$((mx + BASH_REMATCH[1])),$((my + BASH_REMATCH[2])) ${BASH_REMATCH[3]}x${BASH_REMATCH[4]}" "$file"
}

cmd_list() {
  local d
  for d in /tmp/isla-*/; do
    if [ -f "$d/env" ] && [ -O "$d" ]; then
      echo "${d%/} $(cat "$d/configdir")"
    fi
  done
}

# One command to the input helper, waiting for its reply; the lock keeps
# concurrent callers from reading each other's replies.
input_cmd() {
  local reply
  exec 3>"$sandbox/input.lock" 4<>"$sandbox/input.in" 5<>"$sandbox/input.out"
  flock 3
  echo "$*" >&4
  read -r -t 5 reply <&5 || die "the input helper did not answer, see $sandbox/input.log"
  [ "$reply" = ok ] || die "$reply"
}

cmd_move() {
  local extent
  [ $# -eq 2 ] || die "usage: $prog move X Y"
  # Absolute motion is a fraction of the layout's bounding box.
  extent=$(in_sandbox hyprctl monitors -j | jq -r '"\(map(.x + .width) | max) \(map(.y + .height) | max)"')
  input_cmd motion "$1" "$2" "$extent"
}

cmd=${1:-help}
[ $# -gt 0 ] && shift
case $cmd in
start) cmd_start "$@" ;;
stop) cmd_stop ;;
list) cmd_list ;;
env) need_sandbox && print_env ;;
run) need_sandbox && in_sandbox "$@" ;;
qs) need_sandbox && sb_quickshell "$@" ;;
restart) cmd_restart ;;
hyprctl) need_sandbox && in_sandbox hyprctl "$@" ;;
notify) need_sandbox && in_sandbox notify-send "$@" ;;
shot) cmd_shot "$@" ;;
move) need_sandbox && cmd_move "$@" ;;
click) need_sandbox && input_cmd click "${1:-left}" ;;
press) need_sandbox && input_cmd button "${1:-left}" press ;;
release) need_sandbox && input_cmd button "${1:-left}" release ;;
scroll) need_sandbox && input_cmd scroll "${1:?usage: $prog scroll DY}" ;;
key) need_sandbox && input_cmd key "${1:?usage: $prog key COMBO}" ;;
type) need_sandbox && input_cmd type "${1:?usage: $prog type TEXT}" ;;
hold) need_sandbox && input_cmd hold "${1:-none}" ;;
log) need_sandbox && echo "$sandbox/quickshell.log" ;;
help | -h | --help) usage ;;
*)
  usage >&2
  exit 2
  ;;
esac
