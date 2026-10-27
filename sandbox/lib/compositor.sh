# isla-sandbox compositor: its config, the private session bus, and the
# headless Hyprland with its two virtual monitors.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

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
    # Same as the real config: a restarted lock screen takes the lock back.
    allow_session_lock_restore = true
}

ecosystem {
    no_update_news = true
    no_donation_nag = true
}

xwayland {
    enabled = false
}

# Same as the real config: the island, the scrim, Annotate's drawing layer,
# the window switcher, the workspace overview and the Features map animate
# themselves, and the scrim and the drawing layer stay under the island.
layerrule = match:namespace ^isla$, no_anim on
layerrule = match:namespace ^isla-scrim$, no_anim on
layerrule = match:namespace ^isla-scrim$, order 1
layerrule = match:namespace ^isla-annotate$, no_anim on
layerrule = match:namespace ^isla-annotate$, order 1
layerrule = match:namespace ^isla-switcher$, no_anim on
layerrule = match:namespace ^isla-overview$, no_anim on
layerrule = match:namespace ^isla-guide$, no_anim on

# Same as the real config: Alt+Tab drives the window switcher through
# custom events, Alt's release through a transparent release bind
# (modules/hyprland.conf).
bind = ALT, Tab, event, isla-switcher next
bind = ALT SHIFT, Tab, event, isla-switcher prev
bindrtn = ALT, ALT_L, event, isla-switcher commit
bindrtn = ALT SHIFT, ALT_L, event, isla-switcher commit
bindrtn = ALT, ALT_R, event, isla-switcher commit
bindrtn = ALT SHIFT, ALT_R, event, isla-switcher commit

# Same as the real config: Super+grave toggles the workspace overview
# through a custom event.
bind = SUPER, grave, event, isla-overview toggle

# Same as the real config: Super+/ toggles the Features map through a
# custom event, on the ANSI key (code:61) and the ABNT2 one (code:97).
bind = SUPER, code:61, event, isla-guide toggle
bind = SUPER, code:97, event, isla-guide toggle
EOF
}

# Private session bus; services it activates inherit the sandbox env.
start_session_bus() {
  in_sandbox setsid dbus-daemon --session --address="unix:path=$sandbox/r/bus" --nofork --nopidfile \
    >"$sandbox/dbus.log" 2>&1 </dev/null &
}

# Headless Hyprland: DRM on a monitorless card only for buffers, a no-op
# seat (no logind session, so no VT and no input devices), and no export
# of its variables to systemd or D-Bus. $1 is the card.
start_hyprland() {
  local dir=$sandbox rt=$sandbox/r sig="" display=""
  write_hyprland_conf "$dir/hyprland.conf"
  (cd "$dir" && ns_prefix LIBSEAT_BACKEND=noop AQ_DRM_DEVICES="$1" \
    HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_CRASHREPORTER=1 &&
    exec "${ns_enter[@]}" "$(resolve setsid)" "$(resolve Hyprland)" --config "$dir/hyprland.conf" \
      >"$dir/hyprland.log" 2>&1 </dev/null) &

  for _ in $(seq 100); do
    sig=$(find "$rt/hypr" -mindepth 2 -maxdepth 2 -name .socket.sock -printf '%h\n' 2>/dev/null | head -n1 || true)
    display=$(find "$rt" -maxdepth 1 -name 'wayland-*' ! -name '*.lock' -printf '%f\n' 2>/dev/null | head -n1 || true)
    [ -n "$sig" ] && [ -n "$display" ] && break
    grep -qE 'Critical error|terminate called' "$dir/hyprland.log" 2>/dev/null && break
    sleep 0.1
  done
  if [ -z "$sig" ] || [ -z "$display" ]; then
    tail -n 20 "$dir/hyprland.log" >&2 || true
    die "Hyprland did not come up, log above"
  fi
  printf '%s\0' "WAYLAND_DISPLAY=$display" "HYPRLAND_INSTANCE_SIGNATURE=${sig##*/}" >>"$dir/env"
}

# The two monitors, and the compositor's variables for D-Bus activation.
add_monitors() {
  in_sandbox hyprctl output create headless DP-2 >/dev/null
  in_sandbox hyprctl output create headless DP-4 >/dev/null
  in_sandbox dbus-update-activation-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP
}
