# Isla gestures scene world: hides the sandbox pointer and resets the island to defaults between scenes; sourced after lib/steps.sh.
# step_errors is a global of lib/steps.sh.
# shellcheck shell=bash disable=SC2034

world_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
home_ws=""

dp2_workspace() {
  sbx hyprctl monitors -j | python3 -c 'import json,sys; print(next(m["activeWorkspace"]["id"] for m in json.load(sys.stdin) if m["name"] == "DP-2"))'
}

quiet() { sbx qs ipc call "$@" >/dev/null 2>&1 || true; }

# Once per run: the pointer never lands in a shot (hidden only in the
# sandbox's own compositor), DP-2 focused, its workspace remembered.
world_init() {
  sbx hyprctl keyword cursor:invisible true >/dev/null
  sbx hyprctl dispatch focusmonitor DP-2 >/dev/null
  home_ws=$(dp2_workspace)
}

# Buttons let go, apps and views closed, the dev fakes cleared,
# isladevstate reset, DP-2 back on its workspace and focused, the pointer
# parked at 1280,1000, then scenes/base.steps (the mock's data).
world_reset() {
  local fn line
  step_release_all
  for fn in closeLauncher closeWhatsApp closeSlack closeSpotify closeFiles; do quiet isla "$fn"; done
  quiet isladevtimer idle
  quiet isladevcall end
  quiet isladevmeet phase gone
  quiet isladevcal clear
  quiet isladevweather clear
  quiet isladevmedia stop
  # Close and go home on each island (the keys act on the focused monitor),
  # ahead of isladevstate reset, which does the same and more.
  for fn in DP-4 DP-2; do
    sbx hyprctl dispatch focusmonitor "$fn" >/dev/null
    quiet isla glanceClose
    quiet isla glanceHome
  done
  if [ "$(dp2_workspace)" != "$home_ws" ]; then
    sbx hyprctl dispatch workspace "$home_ws" >/dev/null
    sleep 1.5
  fi
  quiet isladevstate reset
  sbx move 1280 1000
  while IFS= read -r -u 6 line; do step_run "$line"; done 6<"$world_dir/scenes/base.steps"
  step_errors=()
  sleep 0.8
}
