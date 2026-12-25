#!/usr/bin/env bash
# Renders every artwork in art/src to a PNG in art/ with headless Chrome.
# Each source is named <name>-<width>x<height>.html; logo sources are
# rendered at the size in their name too. Sources in src/release/ render to
# art/release/.
#
#   ./art/render.sh            all of them
#   ./art/render.sh cover      only sources whose name starts with "cover"
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
profile=$(mktemp -d)
trap 'rm -rf "$profile"' EXIT
# The release and og art are painted grain: pngquant keeps it light without banding.
quant=(pngquant)
command -v pngquant >/dev/null || quant=(nix shell nixpkgs#pngquant -c pngquant)

shopt -s nullglob
for src in "$here"/src/"${1:-}"*.html "$here"/src/release/"${1:-}"*.html; do
  name=$(basename "$src" .html)
  size=${name##*-}
  w=${size%x*}
  h=${size#*x}
  out=$here
  [[ $src == */src/release/* ]] && out=$here/release
  google-chrome-stable --headless=new --disable-gpu --hide-scrollbars \
    --user-data-dir="$profile" --force-device-scale-factor=1 --default-background-color=00000000 \
    --window-size="$w,$h" --virtual-time-budget=4000 \
    --screenshot="$out/$name.png" "file://$src" 2>/dev/null
  if [[ $name == release-* || $name == og-* ]]; then
    "${quant[@]}" --speed 1 --strip -f -o "$out/$name.png" 160 "$out/$name.png"
  fi
  echo "$out/$name.png"
done
