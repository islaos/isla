#!/usr/bin/env bash
# Rebuilds isla-glyphs.woff2: the Nerd Font glyphs the island uses, taken
# from the G table in assets/js/island.js, cut out of the shell's own icon
# font (JetBrainsMono Nerd Font Propo, Theme.iconFont in the QML).
#
#   ./assets/fonts/subset.sh [path/to/JetBrainsMonoNerdFontPropo-Regular.ttf]
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src=${1:-$(fc-list : file family style | grep 'JetBrainsMono Nerd Font Propo' | grep 'style=Regular' | head -1 | cut -d: -f1)}
[ -f "$src" ] || { echo "JetBrainsMono Nerd Font Propo Regular not found; pass its path" >&2; exit 1; }

codes=$(grep -o "'\\\\u{F[0-9A-F]*}'" "$here/../js/island/glyphs.js" | grep -o 'F[0-9A-F]*' | sort -u | sed 's/^/U+/' | paste -sd, -)

nix shell --impure --expr \
  '(builtins.getFlake "nixpkgs").legacyPackages.${builtins.currentSystem}.python3.withPackages (p: [ p.fonttools p.brotli ])' \
  -c pyftsubset "$src" --unicodes="$codes" --flavor=woff2 --layout-features='' --no-hinting \
  --output-file="$here/isla-glyphs.woff2"
echo "$here/isla-glyphs.woff2: $(tr ',' '\n' <<<"$codes" | wc -l) glyphs"
