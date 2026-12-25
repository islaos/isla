#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR
# A stand-in for the nordvpn CLI (5.x output) for the sandbox: status, countries, connect, disconnect, account, login and logout, without any network.
#
# Usage: ISLA_NORDVPN=tools/vpn/fake-nordvpn.sh, then the commands nordvpn takes.
#   State lives in ${ISLA_FAKE_NORDVPN_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-nordvpn}; delete it to start over.
#   The first run starts logged in, or logged out with ISLA_FAKE_NORDVPN_LOGGED_OUT=1.
#   connect takes 2 s; login marks the account logged in about 4 s later.
#   As nordvpnd, connect brings up the nordlynx link and its default route, and disconnect
#   removes the route and deletes the link, unless Meshnet (`set meshnet on|off`) keeps the
#   link up; `-o monitor link route` (ISLA_NORDVPN_IP, standing in for `ip`) prints those as
#   `ip -o monitor link route` does. `drop` (no nordvpn command) is the tunnel lost behind
#   the CLI's back: off, as a disconnect.
set -euo pipefail

recommended="Brazil"
dir="${ISLA_FAKE_NORDVPN_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-nordvpn}"
here="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
# shellcheck source-path=SCRIPTDIR
# shellcheck source=nordvpn-lib/servers.sh
source "$here/nordvpn-lib/servers.sh"
# shellcheck source=nordvpn-lib/link.sh
source "$here/nordvpn-lib/link.sh"
# shellcheck source=nordvpn-lib/status.sh
source "$here/nordvpn-lib/status.sh"

die() {
  echo "$1"
  exit 1
}

connect() {
  local c name token
  logged_in || die "You're not logged in."
  if [[ $# -eq 0 ]]; then c="$recommended"; elif ! c="$(match "$*")"; then
    die "The specified server does not exist."
  fi
  name="$(field "$c" 5) #$(field "$c" 2) ($(field "$c" 1)$(field "$c" 2).nordvpn.com)"
  token="$$-$RANDOM"
  put token "$token"
  put country "$c"
  [[ "$(get state)" != off ]] || link_up
  put state connecting
  echo "Connecting to $name"
  sleep 2
  # A disconnect meanwhile cancelled this connect.
  if [[ "$(get token)" != "$token" || "$(get state)" != connecting ]]; then
    die "The connection was cancelled."
  fi
  put since "$(date +%s)"
  put state connected
  route add
  echo "You are connected to $name!"
}

disconnect() {
  [[ "$(get state)" != off ]] || die "You are not connected to NordVPN."
  teardown
  echo "You are disconnected from NordVPN."
}

# The tunnel lost without a disconnect: nordvpnd gives up, as on a disconnect.
drop() {
  [[ "$(get state)" != off ]] || return 0
  teardown
}

account() {
  logged_in || die "You're not logged in."
  echo "Account Information:"
  echo "Email Address: isla@example.invalid"
  echo "VPN Service: Active (Expires on Dec 31st, 2027)"
}

login() {
  ! logged_in || die "You are already logged in."
  echo "Continue in the browser: https://example.invalid/nordvpn-login"
  # The browser's callback, later; detached so the command exits now.
  (sleep 4 && put logged 1) </dev/null >/dev/null 2>&1 &
  disown
}

logout() {
  logged_in || die "You're not logged in."
  [[ "$(get state)" == off ]] || teardown
  put logged 0
  echo "You are logged out."
}

init
cmd="${1:-}"
shift || true
case "$cmd" in
status) status ;;
countries) printf '%s\n' "${!servers[@]}" | sort ;;
connect | c) connect "$@" ;;
disconnect | d) disconnect ;;
account) account ;;
login) login ;;
logout) logout ;;
drop) drop ;;
set)
  [[ "${1:-}" == meshnet ]] || die "Command '$cmd ${1:-}' doesn't exist."
  meshnet "${2:-}"
  ;;
-o) monitor ;;
*) die "Command '$cmd' doesn't exist." ;;
esac
