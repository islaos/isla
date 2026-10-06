#!/usr/bin/env bash
# Shoots a scene's motion as frames: the sandbox from its trigger (the last step) and the design
# mock playing live, both cropped to the island, side by side in frames/<id>/index.html.
# Usage: frames.sh <scene-id> [count] [interval_ms]   (default 18 frames every 33 ms)
# shellcheck source-path=SCRIPTDIR
set -euo pipefail

here=$(dirname "${BASH_SOURCE[0]}")
# shellcheck source=lib.sh
source "$here/lib.sh"
# shellcheck source=mock.sh
source "$here/mock.sh"
trap mock_down EXIT

id=${1:?usage: frames.sh <scene-id> [count] [interval_ms]}
count=${2:-18}
interval=${3:-33}
need_sandbox
load_scenes
pick_ids "$id" >/dev/null
[[ -z ${SCENE_DEFER[$id]:-} ]] || die "$id is deferred: ${SCENE_DEFER[$id]}"
trig=$(trigger_index "$id")
((trig >= 0)) || die "$id has no trigger step"
mon=${SCENE_MON[$id]}
dir="$OUT_DIR/frames/$id"
rm -rf "$dir"
mkdir -p "$dir"
ensure_rects "$id"
crop=$(scene_crop "$id")
read -r cx cy cw ch <<<"$crop"
sand_t=()
mock_t=()

# The sandbox: the start state, then the trigger in the background while frames are shot at
# fixed times from it. Times are the start and end of each shot, ms after the trigger was sent.
shoot_sandbox() {
  local t0 i s e bg
  if ! start_scene "$id" || ! run_steps "$id" 0 "$trig"; then die "could not drive $id to its start state"; fi
  sleep_ms "$SETTLE_MS"
  t0=$(now_ms)
  run_steps "$id" "$trig" &
  bg=$!
  for ((i = 0; i < count; i++)); do
    s=$(now_ms)
    if ((s < t0 + i * interval)); then sleep_ms $((t0 + i * interval - s)); fi
    s=$(now_ms)
    sbx shot "$mon" "$cx,$cy ${cw}x$ch" "$(printf '%s/sandbox-%02d.png' "$dir" "$i")"
    e=$(now_ms)
    sand_t+=("$((s - t0)) $((e - t0))")
  done
  wait "$bg" || echo "a step after the trigger failed" >&2
  # The trigger ran in a subshell: let go of anything the scene presses or holds.
  if scene_steps "$id" | grep -q '^press'; then sbx release || true; fi
  if scene_steps "$id" | grep -q '^hold'; then sbx hold none || true; fi
  run_step close || true
}

# The mock playing the scene live at 1:1 (the viewer's static layout without static mode). Its
# t=0 is the end of the scene's play(), measured in the page; times are the start of each shot.
shoot_mock() {
  local i s ready te page_lag
  local -a starts=()
  mock_up
  mock_viewport "$mon"
  mock_open "$MOCK_URL#__frames"
  mock_eval "(() => {
    document.body.className = 'is-static';
    const st = document.createElement('style');
    st.textContent = '.ptr, .keycaps { display: none !important; }';
    document.head.append(st);
    const html = document.documentElement;
    window.__f = { readyAt: 0 };
    new MutationObserver(() => {
      if (html.dataset.ready && !window.__f.readyAt) window.__f.readyAt = performance.now();
    }).observe(html, { attributes: true, attributeFilter: ['data-ready'] });
    delete html.dataset.ready;
    location.hash = '$id';
    return 'ok';
  })()" >/dev/null
  ab wait "html[data-ready]" >/dev/null
  ready=$(now_ms)
  for ((i = 0; i < count; i++)); do
    s=$(now_ms)
    if ((s < ready + i * interval)); then sleep_ms $((ready + i * interval - s)); fi
    starts+=("$(now_ms)")
    ab screenshot "$(printf '%s/mock-raw-%02d.png' "$dir" "$i")" >/dev/null
  done
  page_lag=$(mock_eval 'String(Math.round(performance.now() - window.__f.readyAt))')
  te=$(now_ms)
  for ((i = 0; i < count; i++)); do
    mock_t+=("$((starts[i] - te + page_lag))")
    crop_to "$(printf '%s/mock-raw-%02d.png' "$dir" "$i")" "$crop" "$(printf '%s/mock-%02d.png' "$dir" "$i")"
    rm -f "$(printf '%s/mock-raw-%02d.png' "$dir" "$i")"
  done
}

frame_cell() {
  if [[ -f $dir/$1 ]]; then printf '<td><img src="%s"><small>%s</small></td>' "$1" "$2"; else printf '<td class="miss">missing</td>'; fi
}

write_page() {
  local i s e
  {
    cat <<EOF
<!doctype html>
<meta charset="utf-8">
<title>$id: frames</title>
<style>
body { margin: 0; padding: 20px; background: #111318; color: #e6e9f5; font: 14px/1.4 system-ui, sans-serif; }
table { border-collapse: collapse; }
th, td { padding: 6px; border-bottom: 1px solid #2a2d38; vertical-align: top; text-align: left; }
td img { display: block; max-width: 640px; background: #000; }
small { display: block; color: #8a90a2; font: 12px ui-monospace, monospace; }
.miss { color: #e0a060; font-style: italic; }
</style>
<h1>$id: $count frames every $interval ms ($mon, crop $crop)</h1>
<p>Sandbox: t is ms after the trigger step was sent (start..end of the shot; shots take time).
Mock: t is ms after the scene's play() returned, at the start of the shot (live mode).</p>
<table>
<tr><th>#</th><th>Sandbox</th><th>Mock</th></tr>
EOF
    for ((i = 0; i < count; i++)); do
      read -r s e <<<"${sand_t[i]:-? ?}"
      printf '<tr><th>%02d</th>' "$i"
      frame_cell "$(printf 'sandbox-%02d.png' "$i")" "t=+$s..$e ms"
      frame_cell "$(printf 'mock-%02d.png' "$i")" "t=${mock_t[i]:-?} ms"
      echo '</tr>'
    done
    echo '</table>'
  } >"$dir/index.html"
}

shoot_sandbox
shoot_mock || echo "the mock frames failed" >&2
write_page
echo "wrote $dir/index.html"
