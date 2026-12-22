# isla-sandbox compositor: its config, the private session bus, and the
# headless Hyprland with its two virtual monitors.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

write_hyprland_lua() {
  cat >"$1" <<'EOF'
-- isla-sandbox compositor: two headless monitors laid out like the desk.
hl.monitor({ output = "DP-2", mode = "2560x1440@60", position = "0x0", scale = 1 })
hl.monitor({ output = "DP-4", mode = "1920x1080@60", position = "2560x0", scale = 1 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.on("hyprland.start", function()
  hl.exec_cmd("hyprctl setcursor Adwaita 24")
end)

hl.config({
  -- Its log, $XDG_RUNTIME_DIR/hypr/<signature>/hyprland.log
  debug = { disable_logs = false },
  input = { follow_mouse = 2 },
  general = {
    gaps_in = 5,
    gaps_out = 12,
    border_size = 2,
    layout = "dwindle",
  },
  decoration = { rounding = 12 },
  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    background_color = "rgb(5b6170)",
    -- Same as the real config: a restarted lock screen takes the lock back.
    allow_session_lock_restore = true,
  },
  ecosystem = {
    no_update_news = true,
    no_donation_nag = true,
  },
  xwayland = { enabled = false },
})

-- Same as the real config: the island, the scrim, Annotate's drawing layer,
-- the window switcher, the workspace overview and the Features map animate
-- themselves, and the scrim and the drawing layer stay under the island.
hl.layer_rule({ match = { namespace = "^isla$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^isla-scrim$" }, no_anim = true, order = 1 })
hl.layer_rule({ match = { namespace = "^isla-annotate$" }, no_anim = true, order = 1 })
hl.layer_rule({ match = { namespace = "^isla-switcher$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^isla-overview$" }, no_anim = true })
hl.layer_rule({ match = { namespace = "^isla-guide$" }, no_anim = true })

-- Same as the real config: Alt+Tab drives the window switcher through
-- custom events, Alt's release through a transparent release bind
-- (modules/hyprland.lua).
hl.bind("ALT + Tab", hl.dsp.event("isla-switcher next"))
hl.bind("ALT + SHIFT + Tab", hl.dsp.event("isla-switcher prev"))
local switcherCommit = { release = true, transparent = true, non_consuming = true }
hl.bind("ALT + ALT_L", hl.dsp.event("isla-switcher commit"), switcherCommit)
hl.bind("ALT + SHIFT + ALT_L", hl.dsp.event("isla-switcher commit"), switcherCommit)
hl.bind("ALT + ALT_R", hl.dsp.event("isla-switcher commit"), switcherCommit)
hl.bind("ALT + SHIFT + ALT_R", hl.dsp.event("isla-switcher commit"), switcherCommit)

-- Same as the real config: Super+grave toggles the workspace overview
-- through a custom event.
hl.bind("SUPER + grave", hl.dsp.event("isla-overview toggle"))

-- Same as the real config: Super+/ toggles the Features map through a
-- custom event, on the ANSI key (code:61) and the ABNT2 one (code:97).
hl.bind("SUPER + code:61", hl.dsp.event("isla-guide toggle"))
hl.bind("SUPER + code:97", hl.dsp.event("isla-guide toggle"))
EOF
}

# Private session bus; services it activates inherit the sandbox env.
start_session_bus() {
  in_sandbox setsid dbus-daemon --session --address="unix:path=$sandbox/r/bus" --nofork --nopidfile \
    >"$sandbox/dbus.log" 2>&1 </dev/null &
}

# Headless Hyprland: DRM on a monitorless card only for buffers, a no-op
# seat (no logind session, so no VT and no input devices), and no export
# of its variables to systemd or D-Bus. $1 is the card. A CI runner is root in
# a throwaway VM, which Hyprland refuses without its own override.
start_hyprland() {
  local dir=$sandbox rt=$sandbox/r sig="" display="" as_root=()
  [ "$EUID" != 0 ] || [ -z "${CI:-}" ] || as_root=(--i-am-really-stupid)
  write_hyprland_lua "$dir/hyprland.lua"
  (cd "$dir" && ns_prefix LIBSEAT_BACKEND=noop AQ_DRM_DEVICES="$1" \
    HYPRLAND_NO_SD_NOTIFY=1 HYPRLAND_NO_SD_VARS=1 HYPRLAND_NO_CRASHREPORTER=1 &&
    exec "${ns_enter[@]}" "$(resolve setsid)" "$(resolve Hyprland)" --config "$dir/hyprland.lua" "${as_root[@]}" \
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
