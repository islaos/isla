#!/usr/bin/env bash
# Renders every artwork in art/src to a PNG in art/ with headless Chrome.
# Each source is named <name>-<width>x<height>.html; logo sources are
# rendered at the size in their name too.
#
#   ./art/render.sh            all of them
#   ./art/render.sh cover      only sources whose name starts with "cover"
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
profile=$(mktemp -d)
trap 'rm -rf "$profile"' EXIT

for src in "$here"/src/"${1:-}"*.html; do
  name=$(basename "$src" .html)
  size=${name##*-}
  w=${size%x*}
  h=${size#*x}
  google-chrome-stable --headless=new --disable-gpu --hide-scrollbars \
    --user-data-dir="$profile" --force-device-scale-factor=1 --default-background-color=00000000 \
    --window-size="$w,$h" --virtual-time-budget=4000 \
    --screenshot="$here/$name.png" "file://$src" 2>/dev/null
  echo "$here/$name.png"
done
