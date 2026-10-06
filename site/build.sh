#!/usr/bin/env bash
# Bundles the landing page into dist/, one css and one js file per area.
#
#   ./build.sh [out-dir]    (default: dist/ next to this script)
#
# The repo keeps the split sources; the output is what wrangler uploads:
# - assets/css/<area>.css: esbuild inlines each stylesheet's @imports in
#   order and copies the fonts they point to, rebasing their url()s.
# - assets/js/<area>.js: the area's classic scripts joined in the order of
#   their script tags in index.html.
# - index.html, with each area's script tags folded into one tag in place.
# - the fonts with their licenses, images, favicons (also favicon.ico at the
#   root) and the exported artwork the page and its meta tags use.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)

# esbuild from the flake's pinned nixpkgs, when it is not on PATH already.
if ! command -v esbuild >/dev/null; then
  exec nix shell --inputs-from "$here/.." nixpkgs#esbuild -c "$0" "$@"
fi

out=$(realpath -m "${1:-$here/dist}")
case "$here/" in "$out"/*)
  echo "build.sh: refusing to replace $out, it holds the sources" >&2
  exit 1
  ;;
esac

die() {
  echo "build.sh: $*" >&2
  exit 1
}

# The page's split scripts in tag order: assets/js/<area>/....js, one a line.
split_scripts() {
  grep -o 'src="assets/js/[a-z-]*/[^"]*\.js"' "$here/index.html" | sed 's/^src="//; s/"$//'
}

# The areas in the order their scripts load.
areas() {
  split_scripts | awk -F/ '!seen[$3]++ { print $3 }'
}

# True when the file is strict throughout: its code opens with a 'use strict'
# directive, its own or that of the function wrapping the whole file.
is_strict() {
  awk -v q="'" '
    blk { if (/\*\//) blk = 0; next }
    /^[[:space:]]*\/\*/ { if (!/\*\//) blk = 1; next }
    /^[[:space:]]*(\/\/.*)?$/ { next }
    { code[++n] = $0; if (n == 2) exit }
    END {
      strict = "^[[:space:]]*" q "use strict" q ";$"
      exit !(code[1] ~ strict || (code[1] ~ /^\(function \(\) \{$/ && code[2] ~ strict))
    }
  ' "$1"
}

# Joins one area's scripts into assets/js/<area>.js. Every part is already
# strict, so one directive on top keeps a part's top-level 'use strict'
# meaningful once it is no longer first. "\n;\n" between parts keeps a
# trailing line comment or a missing semicolon from joining two statements.
bundle_js() {
  local area=$1 part
  mkdir -p "$out/assets/js"
  {
    printf "'use strict';\n"
    while read -r part; do
      is_strict "$here/$part" || die "$part lacks a 'use strict' prologue"
      cat "$here/$part"
      printf '\n;\n'
    done < <(split_scripts | grep "^assets/js/$area/")
  } >"$out/assets/js/$area.js"
}

# The page's stylesheets, bundled with their imports, fonts beside them. Run
# from here, so the path comments esbuild writes do not depend on the caller.
bundle_css() {
  local entries
  mapfile -t entries < <(grep -o 'href="assets/css/[^"]*\.css"' "$here/index.html" | sed 's/^href="//; s/"$//')
  (cd "$here" && esbuild "${entries[@]}" --bundle --outbase=. --outdir="$out" \
    --loader:.woff2=file --loader:.svg=file --loader:.png=file \
    '--asset-names=[dir]/[name]' --log-level=warning)
}

# index.html with each area's contiguous run of script tags replaced by one
# tag for its bundle, at the same place and indentation.
rewrite_html() {
  awk '
    match($0, /<script src="assets\/js\/[a-z-]+\//) {
      area = substr($0, RSTART + 23, RLENGTH - 24)
      if (area == last) next
      if (area in seen) { print "script tags of " area " are not contiguous" > "/dev/stderr"; exit 1 }
      seen[area] = 1
      last = area
      match($0, /^ */)
      printf "%s<script src=\"assets/js/%s.js\" defer></script>\n", substr($0, 1, RLENGTH), area
      next
    }
    { last = ""; print }
  ' "$here/index.html" >"$out/index.html"
}

copy_assets() {
  mkdir -p "$out/assets/fonts" "$out/art"
  cp --no-preserve=mode "$here"/assets/fonts/*.woff2 "$here"/assets/fonts/LICENSE-*.txt "$out/assets/fonts/"
  cp -r --no-preserve=mode "$here/assets/img" "$here/assets/favicon" "$out/assets/"
  cp --no-preserve=mode "$here/favicon.ico" "$out/"
  cp --no-preserve=mode "$here"/art/*.png "$here"/art/*.svg "$out/art/"
}

rm -rf -- "$out"
mkdir -p "$out"
copy_assets
bundle_css
while read -r area; do
  bundle_js "$area"
done < <(areas)
rewrite_html
echo "build.sh: wrote $out ($(find "$out" -type f | wc -l) files)"
