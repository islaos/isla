#!/usr/bin/env bash
# Bundles and renders the site (landing, docs, privacy, apps, releases; 11 languages) into dist/, one css and one js file per area.
#
#   ./build.sh [out-dir]    (default: dist/ next to this script)
#
# The repo keeps the split sources; the output is what wrangler uploads:
# - assets/css/<area>.css: esbuild inlines each stylesheet's @imports in
#   order and copies the fonts they point to, rebasing their url()s.
# - assets/js/<area>.js: the area's classic scripts joined in the order of
#   their script tags in index.html.
# - the pages: the templates (index, docs, privacy, pages/apps, pages/releases) rendered per language
#   from i18n/ (and pages/releases.json) by lib/render.js, each area's script tags folded into one tag,
#   plus sitemap.xml and robots.txt.
# - assets/js/theme.js and transitions.js as they are: every page loads them
#   blocking in <head> (the theme before the first paint, the view transition
#   listeners before the first render), so they are not areas.
# - assets/js/budget/: the device budget (assets/js/budget/budget.js) as
#   an ES module with framebudget's core, its diagnostics panel a chunk
#   loaded only on `?framebudget`.
# - the fonts with their licenses, images, favicons (also favicon.ico at the
#   root) and the exported artwork the page and its meta tags use.
# - llms.txt, for AI agents: llms/llms.md with every feature of the
#   registry below written in at its marker (llms/llms.js).
#
# The bundling steps live in lib/bundle.sh, which this script sources.
#
# First it installs framebudget from package-lock.json (npm ci) when
# node_modules/ is missing or older than the lockfile. Then it writes the
# feature registry from the shell's own files (registry.sh), which llms.txt
# is built from, loads it with node (registry-check.js), and fails when it
# does not load. It also writes dist/_headers (security headers),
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

# shellcheck source=lib/bundle.sh source-path=SCRIPTDIR
. "$here/lib/bundle.sh"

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
  local pages
  mapfile -t pages < <(find "$out" -name '*.html')
  (cd "$here" && node --input-type=module - "$out/_headers" "${pages[@]}") <<'EOF'
import { bootScript } from "framebudget/boot";
import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";

const [headers, ...pages] = process.argv.slice(process.argv.indexOf("-") + 1);
const marker = /^( *)<!-- framebudget: .* -->$/m;
if (/<\/script/i.test(bootScript)) throw new Error("the boot script closes its own tag");
const tags = (_, indent) =>
  `${indent}<script>${bootScript}</script>\n${indent}<script type="module" src="/assets/js/budget/budget.js"></script>`;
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
  mkdir -p "$out/assets/fonts" "$out/assets/js" "$out/art"
  cp --no-preserve=mode "$here"/assets/fonts/instrument-sans.woff2 "$here"/assets/fonts/LICENSE-instrument-sans.txt "$out/assets/fonts/"
  cp -r --no-preserve=mode "$here/assets/img" "$here/assets/favicon" "$out/assets/"
  cp --no-preserve=mode "$here/assets/favicon/favicon.ico" "$out/"
  cp --no-preserve=mode "$here/assets/js/theme.js" "$here/assets/js/transitions.js" "$out/assets/js/"
  cp --no-preserve=mode "$here"/art/*.png "$here"/art/*.svg "$out/art/"
  # The release headers GitHub release notes link to.
  mkdir -p "$out/art/release"
  cp --no-preserve=mode "$here"/art/release/*.png "$out/art/release/"
}

# Cloudflare's static assets read dist/_headers: a strict CSP (the demo's
# frame, framebudget.dev for the performance report and its
# calibration, and Google Analytics' tag and hits, as Google documents them
# for GA4, are the only other origins; the memory bars' inline `--w`
# widths need style attributes), HSTS, no sniffing, no framing.
write_headers() {
  cat >"$out/_headers" <<'EOF'
/*
  Content-Security-Policy: default-src 'self'; script-src 'self' https://*.googletagmanager.com; frame-src https://design.islaos.org; style-src 'self'; style-src-attr 'unsafe-inline'; img-src 'self' data: https://*.google-analytics.com https://*.googletagmanager.com; font-src 'self'; connect-src 'self' https://framebudget.dev https://*.google-analytics.com https://*.analytics.google.com https://*.googletagmanager.com; object-src 'none'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'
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
node "$here/registry-check.js" "$here/llms/registry.js" >/dev/null || die "the feature registry does not load"
copy_assets
write_headers
node "$here/llms/llms.js" "$here/llms/registry.js" "$here/llms/llms.md" "$out/llms.txt" || die "llms.txt was not written"
check_core
bundle_css
while read -r area; do
  bundle_js "$area"
done < <(areas)
bundle_demos
rewrite_html
render_pages
bundle_budget
inline_boot
echo "build.sh: wrote $out ($(find "$out" -type f | wc -l) files)"
