#!/usr/bin/env bash
# Rebuilds isla-glyphs.woff2 from the Nerd Font glyphs the island and the explorer's feature registry use.
# The glyphs are the G tables in assets/js/island/glyphs.js and
# assets/js/explorer/glyphs.js, and every glyph the
# shell's feature registry names (registry.sh writes their code points into
# assets/js/explorer/registry.js), cut out of the shell's own icon font
# (JetBrainsMono Nerd Font Propo, Theme.iconFont in the QML). It also writes
# isla-glyphs.codes, the code points the font really holds, one a line, which
# build.sh checks the registry against.
#
#   ./assets/fonts/subset.sh [path/to/JetBrainsMonoNerdFontPropo-Regular.ttf]
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src=${1:-$(fc-list : file family style | grep 'JetBrainsMono Nerd Font Propo' | grep 'style=Regular' | head -1 | cut -d: -f1)}
[ -f "$src" ] || { echo "JetBrainsMono Nerd Font Propo Regular not found; pass its path" >&2; exit 1; }

registry="$here/../js/explorer/registry.js"
"$here/../../registry.sh" "$registry" >/dev/null

codes=$(cat "$here/../js/island/glyphs.js" "$here/../js/explorer/glyphs.js" "$registry" | grep -o '\\u{[0-9A-Fa-f]*}' | sed 's/\\u{\(.*\)}/U+\1/' | sort -u | paste -sd, -)

# The Python with fonttools and brotli that pyftsubset needs, from nixpkgs.
python=$(
  cat <<'EOF'
(builtins.getFlake "nixpkgs").legacyPackages.${builtins.currentSystem}.python3.withPackages (p: [ p.fonttools p.brotli ])
EOF
)

out="$here/isla-glyphs.woff2"
nix shell --impure --expr "$python" -c \
  pyftsubset "$src" --unicodes="$codes" --flavor=woff2 --layout-features='' --no-hinting --output-file="$out"
nix shell --impure --expr "$python" -c python3 -c "$(
  cat <<'EOF'
import sys
from fontTools.ttLib import TTFont
print("\n".join(sorted("U+%X" % c for c in TTFont(sys.argv[1]).getBestCmap())))
EOF
)" "$out" >"$here/isla-glyphs.codes"
echo "$here/isla-glyphs.woff2: $(wc -l <"$here/isla-glyphs.codes") glyphs"
