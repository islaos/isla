# isla-sandbox shared helpers: errors, the sandbox pick, running commands in
# its environment and printing its export lines. Sourced by isla-sandbox.sh.
# shellcheck shell=bash

prog=isla-sandbox

die() {
  echo "$prog: $*" >&2
  exit 1
}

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
  k=$(sandbox_var DBUS_SYSTEM_BUS_ADDRESS)
  [ -z "$k" ] || printf 'export DBUS_SYSTEM_BUS_ADDRESS=%q\n' "$k"
  printf 'export ISLA_QS=%q\n' "$(cat "$sandbox/quickshell") -p $(cat "$sandbox/configdir")"
  echo "unset DISPLAY"
}
