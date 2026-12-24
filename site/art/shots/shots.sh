#!/usr/bin/env bash
# Retakes the landing page's feature pictures (assets/img/features/) from the Storybook.
# Needs a built Storybook served on 127.0.0.1:8816, agent-browser and ImageMagick.
#
#   site/art/shots/shots.sh
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
out=$here/../../assets/img/features
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export AGENT_BROWSER_SESSION=isla-shots

# One story on a black and on a white page: the difference between them is the alpha.
capture() { # story theme
  agent-browser open "http://127.0.0.1:8816/iframe.html?id=$1&viewMode=story&globals=islaTheme:$2;islaTime:3" >/dev/null
  agent-browser wait 2000 >/dev/null
  agent-browser eval "$(cat "$here/prep.js")" >/dev/null
  for bg in 000 fff; do
    agent-browser eval "document.documentElement.style.setProperty('background','#$bg','important')" >/dev/null
    agent-browser wait 200 >/dev/null
    agent-browser screenshot "$tmp/$bg.png" >/dev/null
  done
}

# Cuts the island out, trims it to its own box and writes it as WebP, at most $2 pixels wide.
cut_out() { # file width
  magick "$tmp/fff.png" "$tmp/000.png" -compose difference -composite -colorspace gray -negate "$tmp/a.png"
  magick "$tmp/000.png" "$tmp/a.png" -compose divide_src -composite "$tmp/c.png"
  magick "$tmp/c.png" "$tmp/a.png" -alpha off -compose copy_opacity -composite -compose over \
    -bordercolor none -border 2 -trim +repage -resize "$2x>" -quality 78 -define webp:alpha-quality=90 "$1"
}

agent-browser set viewport 1440 900 2 >/dev/null
while read -r -u 3 name story width; do
  mkdir -p "$out/${name%/*}"
  for theme in light dark; do
    capture "$story" "$theme"
    cut_out "$out/$name-$theme.webp" "$width"
    identify -format '%f %wx%h %b\n' "$out/$name-$theme.webp"
  done
done 3<"$here/shots.list"
agent-browser close >/dev/null

# Mail has no story: its picture is cut from the shell's golden shot.
magick "$here/../../../tools/ui/goldens/shell/mail.png" -crop 1032x492+205+0 +repage -quality 82 "$out/answer/mail-dark.webp"
