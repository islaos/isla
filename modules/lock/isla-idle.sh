# isla-idle: hypridle with Isla's lock and idle settings: lock on logind's Lock and before sleep, Lock after and Turn off monitors after, Lock before sleep and Apps can keep the screen awake from idle.json.
# shellcheck shell=bash
#
# The settings are $XDG_STATE_HOME/isla/idle.json, {"lockAfter": 600,
# "monitorsOffAfter": 300, "lockBeforeSleep": true, "appsKeepAwake":
# true}: the times in seconds, 0 for never; a missing file or key, or a
# value that is not a whole number of seconds from 0 to 86400 (a day),
# keeps that default; 600.0 or 6E2 read as 600. The two switches are on
# unless they are exactly false
# (shell/services/power/IdleSettings.qml reads them the same way). The
# Settings app writes the file; the systemd path unit modules/lock
# sets up restarts this service when it changes, since hypridle reads its
# config only at start. The config is rendered into $XDG_RUNTIME_DIR.
#
# hypridle runs ISLA_LOCKER (isla-lock) on logind's Lock signal, and
# `loginctl lock-session` before sleep and after Lock after, so every lock
# goes through logind. inhibit_sleep 3 holds a sleep until the lock
# screen is up (Hyprland's lock notify). Lock before sleep off drops both:
# the machine sleeps unlocked. Keep awake's idle inhibitor, and any app's,
# holds both listeners back (hypridle honours Wayland's, D-Bus' and
# systemd's inhibitors). Apps can keep the screen awake off ignores
# Wayland's and D-Bus' (what players, browsers and games use); Keep awake
# then holds a systemd idle inhibitor too (services/power/KeepAwake).

: "${ISLA_LOCKER:?}" "${XDG_RUNTIME_DIR:?}"
settings=${XDG_STATE_HOME:-$HOME/.local/state}/isla/idle.json
config=$XDG_RUNTIME_DIR/isla-hypridle.conf

# One setting in whole seconds, or its default.
setting() {
  local value=""
  if [ -r "$settings" ]; then
    value=$(jq -r --arg k "$1" '.[$k] | select(type == "number" and . >= 0 and . <= 86400 and . == floor) | floor | tostring' "$settings" 2>/dev/null) || value=""
  fi
  echo "${value:-$2}"
}

# One switch: "false" only when the file says false.
switch() {
  local value=""
  if [ -r "$settings" ]; then
    value=$(jq -r --arg k "$1" '.[$k] == false' "$settings" 2>/dev/null) || value=""
  fi
  [ "$value" = true ] && echo false || echo true
}

lock_after=$(setting lockAfter 600)
monitors_off_after=$(setting monitorsOffAfter 300)
lock_before_sleep=$(switch lockBeforeSleep)
apps_keep_awake=$(switch appsKeepAwake)

if [ "$lock_before_sleep" = true ]; then
  sleep_lines="    before_sleep_cmd = loginctl lock-session
    inhibit_sleep = 3"
else
  sleep_lines="    inhibit_sleep = 0"
fi
if [ "$apps_keep_awake" = true ]; then
  ignore=false
else
  ignore=true
fi

{
  cat <<EOF
general {
    lock_cmd = $ISLA_LOCKER
$sleep_lines
    after_sleep_cmd = hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
    ignore_dbus_inhibit = $ignore
    ignore_wayland_inhibit = $ignore
    ignore_systemd_inhibit = false
}
EOF
  if [ "$lock_after" -gt 0 ]; then
    cat <<EOF

listener {
    timeout = $lock_after
    on-timeout = loginctl lock-session
}
EOF
  fi
  if [ "$monitors_off_after" -gt 0 ]; then
    cat <<EOF

listener {
    timeout = $monitors_off_after
    on-timeout = hyprctl dispatch 'hl.dsp.dpms({ action = "disable" })'
    on-resume = hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
}
EOF
  fi
} >"$config"

exec hypridle --config "$config"
