# isla-sandbox host probes: the input safety check, the DRM card to render
# on, and the quickshell service's binary and environment from systemd.
# shellcheck shell=bash

user_rt=/run/user/$(id -u)
user_bus=unix:path=$user_rt/bus

# The compositor opens input devices through a no-op seat; it must not
# be able to read the real keyboard and mouse. Joysticks are fine (game
# pads get a uaccess ACL): the compositor's libinput ignores them.
refuse_real_input() {
  local i
  for i in /dev/input/event*; do
    if [ -r "$i" ] && ! udevadm info -q property -n "$i" 2>/dev/null | grep -qx 'ID_INPUT_JOYSTICK=1'; then
      die "$i is readable by $(id -un); the sandbox would receive the real input"
    fi
  done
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
