#!/usr/bin/env bash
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

dir="${ISLA_FAKE_NORDVPN_DIR:-${XDG_RUNTIME_DIR:-/tmp}/isla-fake-nordvpn}"
recommended="Brazil"

# id -> "host code|server number|city|IP|display name".
declare -A servers=(
    [Argentina]="ar|12|Buenos Aires|149.102.242.7|Argentina"
    [Australia]="au|603|Sydney|103.137.12.44|Australia"
    [Austria]="at|88|Vienna|37.120.212.19|Austria"
    [Belgium]="be|190|Brussels|185.210.217.83|Belgium"
    [Bosnia_And_Herzegovina]="ba|4|Sarajevo|185.212.111.6|Bosnia and Herzegovina"
    [Brazil]="br|45|Sao Paulo|185.153.176.12|Brazil"
    [Canada]="ca|1572|Toronto|149.88.97.31|Canada"
    [Chile]="cl|21|Santiago|149.88.104.12|Chile"
    [Denmark]="dk|152|Copenhagen|37.120.194.40|Denmark"
    [Finland]="fi|190|Helsinki|196.244.192.51|Finland"
    [France]="fr|811|Paris|45.152.181.7|France"
    [Germany]="de|1052|Frankfurt|217.138.216.124|Germany"
    [India]="in|133|Mumbai|103.211.22.9|India"
    [Ireland]="ie|108|Dublin|77.81.139.21|Ireland"
    [Italy]="it|201|Milan|217.138.197.84|Italy"
    [Japan]="jp|612|Tokyo|156.146.35.90|Japan"
    [Mexico]="mx|80|Mexico City|149.102.239.18|Mexico"
    [Netherlands]="nl|925|Amsterdam|213.232.87.12|Netherlands"
    [Norway]="no|187|Oslo|185.206.225.30|Norway"
    [Poland]="pl|128|Warsaw|37.120.211.59|Poland"
    [Portugal]="pt|79|Lisbon|195.158.248.20|Portugal"
    [Singapore]="sg|524|Singapore|185.205.12.70|Singapore"
    [Spain]="es|143|Madrid|37.120.199.11|Spain"
    [Sweden]="se|508|Stockholm|195.47.238.73|Sweden"
    [Switzerland]="ch|318|Zurich|185.230.125.34|Switzerland"
    [United_Kingdom]="uk|2160|London|185.169.255.9|United Kingdom"
    [United_States]="us|9418|New York|185.244.215.36|United States"
)

# The state files: logged (1 or 0), state (off, connecting or connected),
# country (an id), since (epoch seconds) and token (the running connect).
init() {
    [[ -d "$dir" ]] && return
    mkdir -p "$dir"
    if [[ "${ISLA_FAKE_NORDVPN_LOGGED_OUT:-}" == 1 ]]; then echo 0 >"$dir/logged"; else echo 1 >"$dir/logged"; fi
    echo off >"$dir/state"
}

get() { cat "$dir/$1" 2>/dev/null || true; }
put() { printf '%s\n' "$2" >"$dir/$1"; }
logged_in() { [[ "$(get logged)" == 1 ]]; }

# One `ip -o monitor link` line for the tunnel (new, up or deleted), kept
# in `link` (absent, down or up).
link() {
    local flags="<POINTOPOINT,NOARP>" state=DOWN prefix=""
    case "$1" in
    up) flags="<POINTOPOINT,NOARP,UP,LOWER_UP>" state=UNKNOWN ;;
    deleted) prefix="Deleted " ;;
    esac
    printf '%s7: nordlynx: %s mtu 1420 qdisc noqueue state %s group default \\    link/none\n' "$prefix" "$flags" "$state" >>"$dir/links"
    case "$1" in new) put link down ;; up) put link up ;; deleted) put link absent ;; esac
}

# The link, created if absent, then up.
link_up() {
    [[ "$(get link)" == up ]] && return
    [[ "$(get link)" == down ]] || link new
    link up
}

# The VPN's default route through the tunnel, added or deleted.
route() {
    local prefix=""
    [[ "$1" == add ]] || prefix="Deleted "
    printf '%sdefault dev nordlynx table 205 scope link \n' "$prefix" >>"$dir/links"
}

# The VPN gone (a disconnect or a drop): its route, and the link unless
# Meshnet keeps it.
teardown() {
    put token ""
    put state off
    route delete
    [[ "$(get meshnet)" == on ]] || link deleted
}

meshnet() {
    case "${1:-}" in
    on) put meshnet on; link_up ;;
    off) put meshnet off; [[ "$(get state)" != off ]] || link deleted ;;
    *) echo "Usage: set meshnet on|off"; exit 1 ;;
    esac
    echo "Meshnet is set to '${1}' successfully."
}

# The links' and routes' lines from now on, as `ip -o monitor link route` (blocks).
monitor() {
    touch "$dir/links"
    exec tail -n0 -F "$dir/links"
}

# Field N (1 to 5) of a country's entry.
field() {
    local -a f
    IFS='|' read -r -a f <<<"${servers[$1]}"
    printf '%s' "${f[$2 - 1]}"
}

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

# The id matching a country argument, without case ("united states" too).
match() {
    local want id
    want="${1// /_}"
    for id in "${!servers[@]}"; do
        [[ "${id,,}" == "${want,,}" ]] && { printf '%s' "$id"; return; }
    done
    return 1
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
