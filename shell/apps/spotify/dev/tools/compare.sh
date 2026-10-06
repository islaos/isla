#!/usr/bin/env bash
# Crops the mock's shots and the sandbox shots to each island (plus 40 px), diffs them with
# `magick compare -metric AE -fuzz 6%` and writes /tmp/spotify-compare/index.html.
# Usage: compare.sh [scene-id ...]   (default: every scene; see scene-driver.sh for the workflow)
# shellcheck source-path=SCRIPTDIR
set -euo pipefail

here=$(dirname "${BASH_SOURCE[0]}")
# shellcheck source=lib.sh
source "$here/lib.sh"
# shellcheck source=mock.sh
source "$here/mock.sh"
trap mock_down EXIT

load_scenes
mapfile -t ids < <(pick_ids "$@")
crops="$OUT_DIR/crops"
mkdir -p "$crops" "$OUT_DIR/sandbox"
active=()
for id in "${ids[@]}"; do [[ -n ${SCENE_DEFER[$id]:-} ]] || active+=("$id"); done
ensure_rects "${active[@]}"

# Compares scene $1; prints its table row.
compare_one() {
  local id=$1 crop mock="$MOCK_DIR/shots/$1.png" sand="$OUT_DIR/sandbox/$1.png" ae="" pct="" w h
  local mc="$crops/$id-mock.png" sc="$crops/$id-sandbox.png" dc="$crops/$id-diff.png"
  crop=$(scene_crop "$id")
  rm -f "$mc" "$sc" "$dc"
  [[ -f $mock ]] && crop_to "$mock" "$crop" "$mc"
  [[ -f $sand ]] && crop_to "$sand" "$crop" "$sc"
  if [[ -f $mc && -f $sc ]]; then
    ae=$(magick compare -metric AE -fuzz 6% "$mc" "$sc" "$dc" 2>&1 >/dev/null || true)
    ae=${ae%% *}
    read -r _ _ w h <<<"$crop"
    if [[ $ae =~ ^[0-9.e+]+$ ]]; then
      pct=$(awk -v a="$ae" -v n="$((w * h))" 'BEGIN { printf "%.2f%%", 100 * a / n }')
    else
      ae="error"
    fi
  fi
  echo "${ae:-} ${pct:-}" >&2
  printf '<tr id="%s"><th><a href="#%s">%s</a><small>%s, crop %s</small></th>' "$id" "$id" "$id" "${SCENE_MON[$id]}" "$crop"
  cell "$mc" "mock shot missing"
  cell "$sc" "sandbox shot missing"
  cell "$dc" "no diff"
  if [[ -n $ae ]]; then printf '<td class="n">%s<small>%s</small></td></tr>\n' "$ae" "$pct"; else printf '<td class="n miss">-</td></tr>\n'; fi
}

cell() {
  if [[ -f $1 ]]; then printf '<td><img src="crops/%s?%s" loading="lazy"></td>' "$(basename "$1")" "$(date +%s)"; else printf '<td class="miss">%s</td>' "$2"; fi
}

page_head() {
  cat <<'EOF'
<!doctype html>
<meta charset="utf-8">
<title>Spotify: mock vs sandbox</title>
<style>
body { margin: 0; padding: 20px; background: #111318; color: #e6e9f5; font: 14px/1.4 system-ui, sans-serif; }
table { border-collapse: collapse; }
th, td { padding: 8px; border-bottom: 1px solid #2a2d38; vertical-align: top; text-align: left; }
th small, td small { display: block; color: #8a90a2; font-weight: 400; font-size: 12px; }
td img { display: block; max-width: 460px; background: #000; }
td.n { font: 600 18px/1.2 ui-monospace, monospace; white-space: nowrap; }
.miss { color: #e0a060; font-style: italic; }
a { color: #9ec3e8; }
li { margin: 4px 0; }
</style>
<h1>Spotify: design mock vs sandbox</h1>
<p>Island rect plus 40 px. AE: pixels that differ by more than 6% (magick compare), then the
share of the crop. Text antialiasing differs (Qt vs Chromium); geometry, colors and states must
match.</p>
<table>
<tr><th>Scene</th><th>Mock</th><th>Sandbox</th><th>Diff</th><th>AE</th></tr>
EOF
}

{
  page_head
  deferred=()
  for id in "${ids[@]}"; do
    if [[ -n ${SCENE_DEFER[$id]:-} ]]; then
      deferred+=("$id")
      continue
    fi
    printf '%-26s ' "$id" >&2
    compare_one "$id"
  done
  echo '</table>'
  echo "<h2>Deferred (${#deferred[@]})</h2><ul>"
  for id in "${deferred[@]}"; do
    printf '<li><b>%s</b>: %s</li>\n' "$id" "$(html_esc "${SCENE_DEFER[$id]}")"
  done
  echo '</ul>'
} >"$OUT_DIR/index.html.tmp"
mv "$OUT_DIR/index.html.tmp" "$OUT_DIR/index.html"
echo "wrote $OUT_DIR/index.html"
