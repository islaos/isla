# isla-greeter-session: greetd's default_session command; starts the greeter's Hyprland (hyprland.lua), which runs the login screen (isla-greeter-run).
# shellcheck shell=bash
#
# greetd starts this as the `greeter` user in a session of its own. The
# wrapper modules/greeter/default.nix builds pins ISLA_GREETER_HYPR_CONFIG,
# the greeter's cache folder (where the last user is remembered and
# Quickshell keeps its caches) and the keyboard layout.

: "${ISLA_GREETER_HYPR_CONFIG:?}" "${ISLA_GREETER_CACHE:?}"
export XDG_SESSION_TYPE=wayland XDG_CACHE_HOME=$ISLA_GREETER_CACHE XDG_STATE_HOME=$ISLA_GREETER_CACHE

exec start-hyprland -- --config "$ISLA_GREETER_HYPR_CONFIG"
