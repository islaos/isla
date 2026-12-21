# isla-greeter-run: runs the login screen (shell/greeter.qml, a Quickshell process) inside the greeter's Hyprland, then ends that Hyprland, so greetd takes the seat back (to start the session after a sign-in, or to start the greeter again if it died).
# shellcheck shell=bash
#
# Started by modules/greeter/hyprland.lua's hyprland.start hook. The
# wrapper modules/greeter/default.nix builds pins ISLA_GREETER_QS and
# ISLA_GREETER_CONFIG; Quickshell's crash handler stays off so a crash ends
# the process (and the compositor) instead of relaunching in place.

: "${ISLA_GREETER_QS:?}" "${ISLA_GREETER_CONFIG:?}"
export QS_DISABLE_CRASH_HANDLER=1

"$ISLA_GREETER_QS" -p "$ISLA_GREETER_CONFIG" || echo "isla-greeter: the login screen ended with $?" >&2
# The dispatcher's name is Lua's (Hyprland 0.56 and later); a compositor that
# does not know it is asked to end the plain way.
hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1 || pkill -TERM -u "$(id -u)" -x Hyprland || true
