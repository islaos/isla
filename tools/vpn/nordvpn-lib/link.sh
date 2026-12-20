#!/usr/bin/env bash
# shellcheck shell=bash disable=SC2154
# The fake nordvpn's state files and its nordlynx link and route, as `ip -o monitor` prints them. Sourced by fake-nordvpn.sh.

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
