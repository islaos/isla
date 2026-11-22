# isla-sandbox help text, printed by `isla-sandbox help` and on a bad command.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

usage() {
  cat <<EOF
usage: $prog [-s DIR] COMMAND [ARGS]

Runs an Isla config (Quickshell, the same binary and environment as the
user's quickshell service) inside a headless Hyprland with two virtual
monitors, DP-2 2560x1440 at 0,0 and DP-4 1920x1080 at 2560,0, on its own
D-Bus session bus and its own XDG dirs under DIR (/tmp/isla-XXXXXX).
Nothing shows on the real screens and no real input reaches it. All it
runs lives in a user, mount and pid namespace with a /run and /dev of its
own: the system bus, the user's runtime dir (session bus, Wayland,
Hyprland, PipeWire) and the X11 sockets lead to the sandbox's own or to
nothing, no other daemon's socket or device is there, the live session's
processes are out of sight, and no_new_privs keeps setuid programs such
as pkexec and file capabilities from raising anything. The VPN, the
monitors' brightness, Paseo and Mail run against fakes.

Commands:
  start CONFIG_DIR [OPTIONS]
                         start a sandbox; prints export lines to eval
      --with-logins      copy the web apps' profiles (WhatsApp, Slack,
                         Discord, Telegram, YouTube Music) and the Spotify client id
                         (Spotify stays signed out)
      --with-spotify-login
                         copy the Spotify token too; the sandbox never
                         refreshes it (ISLA_SPOTIFY_NO_REFRESH=1), so it
                         signs out when the access token expires (< 1 h)
      --with-system-fakes
                         a private system bus with fake NetworkManager,
                         BlueZ, UPower, power profiles, logind and polkit
                         (with a fake polkit agent helper); without it the
                         sandbox has no system bus
      --with-audio       a private PipeWire with two null sinks (Studio
                         speakers, Headset) and a null source (Desk
                         microphone); implies --with-system-fakes
      --slow-cpu         Quickshell capped to about 1 GHz on two CPUs
                         (ISLA_SANDBOX_SLOW_MHZ, ISLA_SANDBOX_SLOW_CPUS)
      --devtools PORT    QtWebEngine remote debugging on 127.0.0.1:PORT
      --qml-debug PORT   Quickshell's QML debugger on PORT, for qmlprofiler
                         (tools/perf/binding-rate.sh); Quickshell then runs
                         offline, in a network namespace with only loopback
      --with-real-paseo  the Paseo glance talks to the real daemon on
                         loopback (and can answer real agents) instead of
                         its fake (ISLA_PASEO_FAKE=1)
      --with-real-mail   Mail's helper reads the real accounts (through
                         the sandbox's session bus) instead of its fixture
                         (ISLA_MAIL_FAKE=1)
      --env KEY=VALUE    extra environment for Quickshell (repeatable;
                         ISLA_* variables of the caller pass on their own)
  stop                   stop the sandbox, kill what it started, remove DIR
  list                   list running sandboxes
  env                    print the export lines again
  run CMD [ARGS]         run CMD inside the sandbox (namespace, bus,
                         display, dirs)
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
  drag [--hz N] X1 Y1 X2 Y2 ...
                         a left drag along the points at N motion events
                         a second (default 240), like a mouse drawing
  hold [MODS]            keep modifiers down for the clicks and drags that
                         follow: ctrl, ctrl+shift; none (default) lets go
  scroll DY              scroll DY wheel steps, positive is down
  key COMBO              tap a key: Return, Escape, ctrl+a, super
  keydown|keyup KEY      hold a key down (the client repeats it) and let go
  type TEXT              type ASCII TEXT on the virtual keyboard
  log                    print the Quickshell log path
  fake AREA ...          drive the fakes: wifi, wired, bt, power, session,
                         polkit, tailscale, wallhaven, steam
                         (--with-system-fakes),
                         stream, capture, camera add, share (--with-audio),
                         camera open, switch (a replayed NixOS switch);
                         e.g. fake wifi add Office --psk hunter22, fake
                         wired unplug, fake bt add
                         Keyboard --kind keyboard --code 123456, fake power
                         hold performance com.example.Game, fake session
                         lock, fake stream add Music, fake tailscale
                         operator off, fake wallhaven mode NAME|stats (NAME:
                         ok, slow, html, lie, huge, chunked-huge, error,
                         redirect), fake wallhaven delay toplist 3, fake
                         wallhaven throttle 2|off, fake steam we off|on,
                         fake steam unmount|mount, fake steam empty|fill|fresh,
                         fake steam items 2500, fake steam add, fake steam
                         clips DIR (the clean test clips only), fake steam
                         mode NAME|stats (NAME: ok, error, redirect, html,
                         lie, huge, giant), fake steam filter off|on, fake
                         steam delay trend 3, fake steam throttle 2|off,
                         fake steam running default|one|none (Settings >
                         Games' running games),
                         fake switch fail, fake switch next units (how
                         the card's Switch ends), fake capture add Discord, fake
                         camera open Zoom; docs/sandbox.md

The sandbox is picked with -s DIR or \$ISLA_SANDBOX (set by the export
lines). ISLA_SANDBOX_DRM_DEVICE forces the DRM card the compositor renders
with (default: a card with no connected monitor). ISLA_SANDBOX_QUICKSHELL
starts another quickshell binary than the service's (an absolute path).
EOF
}
