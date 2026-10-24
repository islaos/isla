#!/usr/bin/env bash
# A stand-in for libsecret's secret-tool for the sandbox: store, lookup and clear by a `service` attribute, kept in plain files under the runtime dir.
#
# Usage: ISLA_SECRET_TOOL=tools/wallhaven/fake-secret-tool.sh (isla-system honours it only inside an isla-sandbox).
#   store --label LABEL service NAME   reads the secret from stdin
#   lookup service NAME                prints it; exit 1 when there is none
#   clear service NAME                 forgets it
#   Secrets live in $XDG_RUNTIME_DIR/fake-keyring/NAME (mode 600, dir 700); every call's argv (never a secret)
#   is appended to $XDG_RUNTIME_DIR/fake-keyring/calls.log.
#   With $XDG_RUNTIME_DIR/fake-keyring/off present it acts as secret-tool with no Secret Service running:
#   every command writes the error to stderr and exits 1.
set -euo pipefail

dir="${XDG_RUNTIME_DIR:-/tmp}/fake-keyring"
umask 077
mkdir -p "$dir"
chmod 700 "$dir"
printf '%q ' "$@" >>"$dir/calls.log"
printf '\n' >>"$dir/calls.log"

if [ -e "$dir/off" ]; then
    echo "secret-tool: The name org.freedesktop.secrets was not provided by any .service files" >&2
    exit 1
fi

die() {
    echo "fake-secret-tool: $*" >&2
    exit 2
}

cmd="${1:-}"
if [ $# -gt 0 ]; then
    shift
fi
if [ "$cmd" = store ]; then
    if [ "${1:-}" != --label ] || [ $# -lt 2 ]; then
        die "store needs --label LABEL"
    fi
    shift 2
fi
if [ $# -ne 2 ] || [ "$1" != service ]; then
    die "expected: service NAME"
fi
if [[ ! $2 =~ ^[A-Za-z0-9._-]+$ ]]; then
    die "bad service name"
fi
file="$dir/$2"

case "$cmd" in
store)
    cat >"$file.tmp"
    chmod 600 "$file.tmp"
    mv "$file.tmp" "$file"
    ;;
lookup)
    if [ ! -s "$file" ]; then
        exit 1
    fi
    cat "$file"
    ;;
clear)
    rm -f "$file"
    ;;
*)
    die "unknown command: $cmd (store, lookup, clear)"
    ;;
esac
