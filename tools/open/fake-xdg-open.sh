#!/usr/bin/env bash
# A stand-in for xdg-open in isla-sandbox: logs its arguments to the sandbox's fakes/xdg-open.log and opens nothing.
#
# Usage: ISLA_XDG_OPEN=tools/open/fake-xdg-open.sh (isla-sandbox sets it). Each call appends one
# line, its argv space separated (line breaks turned into spaces), to
# $ISLA_SANDBOX_OWNED/fakes/xdg-open.log and exits 0. Outside a sandbox it only says so on stderr.
set -euo pipefail

line="$*"
line=${line//[$'\n\r']/ }
if [ -z "${ISLA_SANDBOX_OWNED:-}" ]; then
    echo "fake-xdg-open: not in an isla-sandbox, nothing logged: $line" >&2
    exit 0
fi
mkdir -p "$ISLA_SANDBOX_OWNED/fakes"
printf '%s\n' "$line" >>"$ISLA_SANDBOX_OWNED/fakes/xdg-open.log"
