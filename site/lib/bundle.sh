# shellcheck shell=bash disable=SC2154
# The html and asset bundling steps of build.sh: the page's split scripts joined per area, the
# stylesheet bundled with its imports, and index.html rewritten to load the bundles. Sourced by
# build.sh, which sets $here (the site directory), $out (the output) and die.

# The page templates, whose script tags name the areas.
pages="index docs privacy pages/apps pages/releases"

# One template's split scripts in tag order: assets/js/<area>/....js, one a line.
page_scripts() {
  grep -o 'src="/assets/js/[a-z-]*/[^"]*\.js"' "$here/$1.html" | sed 's/^src="\///; s/"$//'
}

# Every area's scripts, from the first template that loads the area (core is the same on all).
split_scripts() {
  local page
  for page in $pages; do
    page_scripts "$page"
  done | awk -F/ '!seen[$0]++'
}

# The areas in the order their scripts load.
areas() {
  split_scripts | awk -F/ '!seen[$3]++ { print $3 }'
}

# The partials' and templates' stylesheet hrefs and every page's script areas stay in step: a core
# script missing from a page would leave it without the bundle's parts.
check_core() {
  local page
  for page in $pages; do
    [ "$(page_scripts "$page" | grep '^assets/js/core/')" = "$(page_scripts index | grep '^assets/js/core/')" ] || die "$page.html loads another core than index.html"
  done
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
  mapfile -t entries < <(grep -oh 'href="/assets/css/[^"]*\.css"' "$here/partials/head.html" | sed 's/^href="\///; s/"$//' | sort -u)
  (cd "$here" && esbuild "${entries[@]}" --bundle --outbase=. --outdir="$out" \
    --loader:.woff2=file --loader:.svg=file --loader:.png=file '--external:/assets/img/*' \
    '--asset-names=[dir]/[name]' --log-level=warning)
}

# Each template with every area's contiguous run of script tags replaced by one tag for its bundle,
# at the same place and indentation, into $out/.tpl for render.js.
rewrite_html() {
  local page
  mkdir -p "$out/.tpl/pages"
  for page in $pages; do
    awk '
      match($0, /<script src="\/assets\/js\/[a-z-]+\//) {
        area = substr($0, RSTART + 24, RLENGTH - 25)
        if (area == last) next
        if (area in seen) { print "script tags of " area " are not contiguous" > "/dev/stderr"; exit 1 }
        seen[area] = 1
        last = area
        match($0, /^ */)
        # core fits the header (nav.js), so the first frame, the one a view transition takes, waits for it.
        printf "%s<script src=\"/assets/js/%s.js\" defer%s></script>\n", substr($0, 1, RLENGTH), area, area == "core" ? " blocking=\"render\"" : ""
        next
      }
      { last = ""; print }
    ' "$here/$page.html" >"$out/.tpl/$page.html"
  done
}

# Every language's pages, the sitemap and robots.txt (lib/render.js); the templates go after.
render_pages() {
  node "$here/lib/render.js" "$out/.tpl" "$out" || die "the pages were not rendered"
  rm -rf -- "$out/.tpl"
}

# The features' demos, each its own file, loaded by sections/demos.js when it nears the view.
bundle_demos() {
  (cd "$here" && esbuild assets/js/demos/*.js --minify --outdir="$out/assets/js/demos" --log-level=warning)
}
