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

# "1 hour 2 minutes 3 seconds" for a number of seconds.
duration() {
    local s=$1 out="" n unit
    for unit in day:86400 hour:3600 minute:60 second:1; do
        n=$((s / ${unit#*:}))
        s=$((s % ${unit#*:}))
        ((n > 0)) || continue
        out+="$n ${unit%%:*}$([[ $n == 1 ]] || echo s) "
    done
    out="${out:-0 seconds }"
    printf '%s' "${out% }"
}

status() {
    local state c up
    state="$(get state)"
    if [[ "$state" == connecting ]]; then echo "Status: Connecting"; return; fi
    if [[ "$state" != connected ]]; then echo "Status: Disconnected"; return; fi
    c="$(get country)"
    up=$(($(date +%s) - $(get since)))
    echo "Status: Connected"
    echo "Server: $(field "$c" 5) #$(field "$c" 2)"
    echo "Hostname: $(field "$c" 1)$(field "$c" 2).nordvpn.com"
    echo "IP: $(field "$c" 4)"
    echo "Country: $(field "$c" 5)"
    echo "City: $(field "$c" 3)"
    echo "Current technology: NORDLYNX"
    echo "Current protocol: UDP"
    echo "Post-quantum VPN: Disabled"
    awk -v s="$up" 'function size(k) { return k >= 1048576 ? sprintf("%.2f GiB", k / 1048576) : k >= 1024 ? sprintf("%.2f MiB", k / 1024) : sprintf("%.2f KiB", k) }
        BEGIN { printf "Transfer: %s received, %s sent\n", size(s * 38 + 120), size(s * 5.6 + 12.4) }'
    echo "Uptime: $(duration "$up")"
}

connect() {
    local c name token
    if ! logged_in; then echo "You're not logged in."; exit 1; fi
    if [[ $# -eq 0 ]]; then c="$recommended"; elif ! c="$(match "$*")"; then echo "The specified server does not exist."; exit 1; fi
    name="$(field "$c" 5) #$(field "$c" 2) ($(field "$c" 1)$(field "$c" 2).nordvpn.com)"
    token="$$-$RANDOM"
    put token "$token"
    put country "$c"
    [[ "$(get state)" != off ]] || link_up
    put state connecting
    echo "Connecting to $name"
    sleep 2
    # A disconnect meanwhile cancelled this connect.
    if [[ "$(get token)" != "$token" || "$(get state)" != connecting ]]; then echo "The connection was cancelled."; exit 1; fi
    put since "$(date +%s)"
    put state connected
    route add
    echo "You are connected to $name!"
}

disconnect() {
    if [[ "$(get state)" == off ]]; then echo "You are not connected to NordVPN."; exit 1; fi
    teardown
    echo "You are disconnected from NordVPN."
}

# The tunnel lost without a disconnect: nordvpnd gives up, as on a disconnect.
drop() {
    [[ "$(get state)" != off ]] || return 0
    teardown
}

account() {
    if ! logged_in; then echo "You're not logged in."; exit 1; fi
    echo "Account Information:"
    echo "Email Address: isla@example.invalid"
    echo "VPN Service: Active (Expires on Dec 31st, 2027)"
}

login() {
    if logged_in; then echo "You are already logged in."; exit 1; fi
    echo "Continue in the browser: https://example.invalid/nordvpn-login"
    # The browser's callback, later; detached so the command exits now.
    (sleep 4 && put logged 1) </dev/null >/dev/null 2>&1 &
    disown
}

logout() {
    if ! logged_in; then echo "You're not logged in."; exit 1; fi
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
    [[ "${1:-}" == meshnet ]] || { echo "Command '$cmd ${1:-}' doesn't exist."; exit 1; }
    meshnet "${2:-}"
    ;;
-o) monitor ;;
*)
    echo "Command '$cmd' doesn't exist."
    exit 1
    ;;
esac
