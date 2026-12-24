#!/usr/bin/env bash
# Retakes the pictures of the real shell (switcher, overview, Capture, Annotate, Mail,
# wallpapers) from isla-sandbox, in both themes. Every window and message is invented;
# nothing runs on the live session. Needs isla-sandbox, nix and ImageMagick.
#
#   site/art/shots/shell.sh
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
root=$here/../../..
out=$root/site/assets/img/features
tmp=$(mktemp -d)
dir=
cleanup() {
  [ -z "$dir" ] || isla-sandbox -s "$dir" stop >/dev/null
  rm -rf -- "$tmp"
}
trap cleanup EXIT

# shellcheck source=shell-lib.sh source-path=SCRIPTDIR
. "$here/shell-lib.sh"
# shellcheck source=shell-views.sh source-path=SCRIPTDIR
. "$here/shell-views.sh"

boot
desk
# The switcher first, while three windows keep its card narrow.
windows_first
for theme in light dark; do
  set_theme "$theme"
  take_switcher "$theme"
done
windows_rest
for theme in light dark; do
  set_theme "$theme"
  take_overview "$theme"
done
for theme in light dark; do
  set_theme "$theme"
  take_capture "$theme"
  take_panels "$theme"
done
identify -format '%f %wx%h %b\n' "$out"/{open/{switcher,overview},{capture/{bar,annotate},run/wallpaper},answer/mail}-*.webp
