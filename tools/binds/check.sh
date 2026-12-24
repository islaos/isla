#!/usr/bin/env bash
# With nothing configured the Hyprland binds are the recorded ones: every hl.* call of modules/hyprland.lua and modules/islaos/hyprland.lua, in order, against the .golden files here. After an intended change to the defaults, run with --update.
#
# Usage: tools/binds/check.sh [--update]  (needs lua on PATH)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$here/../..
export XDG_CONFIG_HOME=/nonexistent
# What Home Manager prepends with every part on.
prelude='isla_binds = { keys = {}, palette = true, wallpaper = true, lock = "isla-lock" }'

check() {
  local golden=$here/$1 got
  shift
  got=$(lua "$here/record.lua" "$@")
  if [ "${update:-}" = 1 ]; then
    printf '%s\n' "$got" >"$golden"
  else
    diff -u "$golden" - <<<"$got"
  fi
}

[ "${1:-}" = --update ] && update=1
check isla.golden "$root/modules/hyprland.lua" "$prelude"
check islaos.golden "$root/modules/islaos/hyprland.lua"
echo "binds: the recorded binds hold"
