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
# - index.html, with each area's script tags folded into one tag in place
#   (the explorer's tags too, inside the template it loads them from), and
#   privacy.html, the privacy policy, which has no area scripts.
# - assets/js/budget/: the device budget (assets/js/budget/budget.js) as
#   an ES module with framebudget's core, its diagnostics panel a chunk
#   loaded only on `?framebudget`.
# - the fonts with their licenses, images, favicons (also favicon.ico at the
#   root) and the exported artwork the page and its meta tags use.
# - llms.txt, for AI agents: llms/llms.md with every feature of the
#   registry below written in at its marker (llms/llms.js).
#
# First it installs framebudget from package-lock.json (npm ci) when
# node_modules/ is missing or older than the lockfile. Then it writes the
# explorer's feature registry from the shell's own
# files (registry.sh), loads it with node (registry-check.js), and fails when
# it does not load or lacks a name the explorer reads, when a demo names a
# feature the registry no longer has, or when a feature's glyph is missing
# from isla-glyphs.woff2. It also writes dist/_headers (security headers),
# and inlines framebudget's boot script at the marker in index.html's
# <head>, its hash in the CSP's script-src.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)

# node_modules/ holds what package-lock.json pins.
deps_current() {
  [ -f "$here/node_modules/.package-lock.json" ] && [ ! "$here/package-lock.json" -nt "$here/node_modules/.package-lock.json" ]
}

# esbuild and node (npm too, to install) from the flake's pinned nixpkgs, when they are not on PATH already.
if ! command -v esbuild >/dev/null || ! command -v node >/dev/null || { ! deps_current && ! command -v npm >/dev/null; }; then
  exec nix shell --inputs-from "$here/.." nixpkgs#esbuild nixpkgs#nodejs -c "$0" "$@"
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

# The registry's feature ids, one a line.
feature_ids() {
  sed -n 's/^ *f("\([a-z0-9-]*\)",.*/\1/p' "$here/../shell/services/guide/features.js"
}

# Every feature the desk reaches by name (explorer/desk/reach.js's REACH
# table and its list of Settings pages), and every `data-play` button of the
# page, must be a feature.
check_demos() {
  local id ids reach
  ids=$(feature_ids)
  reach="$here/assets/js/explorer/desk/reach.js"
  {
    sed -n '/const REACH = {/,/^  };/p' "$reach" | sed -n "s/^    '\{0,1\}\([a-z0-9-]*\)'\{0,1\}: .*/\1/p"
    grep "REACH\[id\] = setting" "$reach" | grep -o "'[a-z0-9-]*'" | tr -d "'"
    grep -o 'data-play="[a-z0-9-]*"' "$here/index.html" | sed 's/data-play="\(.*\)"/\1/'
  } |
    while read -r id; do
      grep -qx "$id" <<<"$ids" || die "'$id' (explorer/desk/reach.js or a data-play button) is no longer in features.js"
    done
}

# Every glyph the registry names must be in the subset font, as listed in
# isla-glyphs.codes beside it (assets/fonts/subset.sh writes both).
check_glyphs() {
  local missing
  missing=$(grep -o '\\u{[0-9A-Fa-f]*}' "$here/assets/js/explorer/registry.js" | sed 's/\\u{\(.*\)}/U+\1/' | sort -u |
    comm -23 - <(sort -u "$here/assets/fonts/isla-glyphs.codes"))
  [ -z "$missing" ] || die "isla-glyphs.woff2 lacks feature glyphs $(tr '\n' ' ' <<<"$missing"); run assets/fonts/subset.sh"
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

# The pages' stylesheets, bundled with their imports, fonts beside them. Run
# from here, so the path comments esbuild writes do not depend on the caller.
bundle_css() {
  local entries
  mapfile -t entries < <(grep -oh 'href="assets/css/[^"]*\.css"' "$here/index.html" "$here/privacy.html" | sed 's/^href="//; s/"$//' | sort -u)
  (cd "$here" && esbuild "${entries[@]}" --bundle --outbase=. --outdir="$out" \
    --loader:.woff2=file --loader:.svg=file --loader:.png=file \
    '--asset-names=[dir]/[name]' --log-level=warning)
}

# index.html with each area's contiguous run of script tags replaced by one
# tag for its bundle, at the same place and indentation; privacy.html as it is.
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
  cp --no-preserve=mode "$here/privacy.html" "$out/privacy.html"
}

# The device budget as an ES module; esbuild splits the diagnostics panel,
# which the core imports only on `?framebudget`, into its own chunk.
bundle_budget() {
  (cd "$here" && esbuild assets/js/budget/budget.js --bundle --format=esm --splitting --minify \
    --outdir="$out/assets/js/budget" '--chunk-names=[name]-[hash]' --log-level=warning)
}

# framebudget's boot script, inline at the marker comment in each page's
# <head> (it must run before the first paint), then the module that keeps its
# decision current; the script's hash joins the CSP's script-src in _headers.
inline_boot() {
  (cd "$here" && node --input-type=module - "$out/_headers" "$out/index.html" "$out/privacy.html") <<'EOF'
import { bootScript } from "framebudget/boot";
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";

const [headers, ...pages] = process.argv.slice(process.argv.indexOf("-") + 1);
const marker = /^( *)<!-- framebudget: .* -->$/m;
if (/<\/script/i.test(bootScript)) throw new Error("the boot script closes its own tag");
const tags = (_, indent) =>
  `${indent}<script>${bootScript}</script>\n${indent}<script type="module" src="assets/js/budget/budget.js"></script>`;
for (const html of pages) {
  const page = readFileSync(html, "utf8");
  if (!marker.test(page)) throw new Error(`${html} lacks the framebudget marker`);
  writeFileSync(html, page.replace(marker, tags));
}
const hash = createHash("sha256").update(bootScript).digest("base64");
const csp = readFileSync(headers, "utf8");
if (!csp.includes("script-src 'self'")) throw new Error("_headers lacks script-src 'self'");
writeFileSync(headers, csp.replace("script-src 'self'", `script-src 'self' 'sha256-${hash}'`));
EOF
}

copy_assets() {
  mkdir -p "$out/assets/fonts" "$out/art"
  cp --no-preserve=mode "$here"/assets/fonts/*.woff2 "$here"/assets/fonts/LICENSE-*.txt "$out/assets/fonts/"
  cp -r --no-preserve=mode "$here/assets/img" "$here/assets/favicon" "$out/assets/"
  cp --no-preserve=mode "$here/favicon.ico" "$out/"
  cp --no-preserve=mode "$here"/art/*.png "$here"/art/*.svg "$out/art/"
}

# Cloudflare's static assets read dist/_headers: a strict CSP (Turnstile's
# script and frame, framebudget.dev for the performance report and its
# calibration, and Google Analytics' tag and hits, as Google documents them
# for GA4, are the only other origins; the memory chart's inline `--open`
# widths need style attributes), HSTS, no sniffing, no framing.
write_headers() {
  cat >"$out/_headers" <<'EOF'
/*
  Content-Security-Policy: default-src 'self'; script-src 'self' https://challenges.cloudflare.com https://*.googletagmanager.com; frame-src https://challenges.cloudflare.com; style-src 'self'; style-src-attr 'unsafe-inline'; img-src 'self' data: https://*.google-analytics.com https://*.googletagmanager.com; font-src 'self'; connect-src 'self' https://framebudget.dev https://*.google-analytics.com https://*.analytics.google.com https://*.googletagmanager.com; object-src 'none'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'
  Strict-Transport-Security: max-age=31536000; includeSubDomains
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin
  X-Frame-Options: DENY
EOF
}

rm -rf -- "$out"
mkdir -p "$out"
deps_current || (cd "$here" && npm ci --ignore-scripts --no-audit --no-fund >/dev/null)
"$here/registry.sh" >/dev/null
node "$here/registry-check.js" "$here/assets/js/explorer/registry.js" >/dev/null || die "the feature registry does not load"
check_demos
check_glyphs
copy_assets
write_headers
node "$here/llms/llms.js" "$here/assets/js/explorer/registry.js" "$here/llms/llms.md" "$out/llms.txt" || die "llms.txt was not written"
bundle_css
while read -r area; do
  bundle_js "$area"
done < <(areas)
rewrite_html
bundle_budget
inline_boot
echo "build.sh: wrote $out ($(find "$out" -type f | wc -l) files)"
