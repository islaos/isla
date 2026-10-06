#!/usr/bin/env bash
# Drives the real shell in isla-sandbox to each design mock scene's end state and shoots it.
#
# Usage (from the checkout; ISLA_SPOTIFY_MOCK=1 makes Spotify use the dev mock backend):
#   nix run .#isla-sandbox -- start "$PWD/shell" --env ISLA_SPOTIFY_MOCK=1   # eval its exports
#   tools=shell/apps/spotify/dev/tools
#   $tools/scene-driver.sh [scene-id ...]   # default: all 95; shots in /tmp/spotify-compare/sandbox
#   $tools/compare.sh [scene-id ...]        # crops, diffs, /tmp/spotify-compare/index.html
#   $tools/frames.sh <scene-id> [count] [interval_ms]   # frame strips of the scene's trigger
#   isla-sandbox -s "$ISLA_SANDBOX" stop
# The mock (SPOTIFY_MOCK_DIR, default ~/isla-mocks/spotify-final) is served on MOCK_PORT
# (8491) by compare.sh and frames.sh when nothing answers there, and stopped after.
# Env: ISLA_SANDBOX (required here), SETTLE_MS (wait before the shot, 1200), PIN_MS (after the
# position is re-set, 1200), CLOSE_MS (after the reset, 450), SPOTIFY_COMPARE_DIR
# (/tmp/spotify-compare), ISLA_SANDBOX_CMD (isla-sandbox).
# Scenes and their steps: scenes/*.steps (format in scenes/now-playing.steps); deferred scenes
# are listed and skipped.
# shellcheck source-path=SCRIPTDIR
set -euo pipefail

# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

need_sandbox
load_scenes
mapfile -t ids < <(pick_ids "$@")
mkdir -p "$OUT_DIR/sandbox"

failed=0
for id in "${ids[@]}"; do
  if [[ -n ${SCENE_DEFER[$id]:-} ]]; then
    echo "skip $id (deferred: ${SCENE_DEFER[$id]})"
    continue
  fi
  shot="$OUT_DIR/sandbox/$id.png"
  rm -f "$shot"
  if start_scene "$id" && run_steps "$id"; then
    sleep_ms "$SETTLE_MS"
    pin_clock "$id" || echo "could not pin the clock of $id" >&2
    sbx shot "${SCENE_MON[$id]}" "$shot"
    echo "ok   $id"
  else
    echo "FAIL $id"
    failed=$((failed + 1))
  fi
  end_scene
done
run_step close || true
((failed == 0)) || die "$failed scene(s) failed"
