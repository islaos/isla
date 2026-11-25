# Isla calendar scene world: hides the sandbox pointer and puts the island and the fake calendar back to the fixture between scenes.
# Sourced after tools/gestures/lib/steps.sh and lib/cal-steps.sh; step_errors is a global of steps.sh.
# shellcheck shell=bash disable=SC2034,SC2154

cal_world_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

cal_quiet() { sbx qs ipc call "$@" >/dev/null 2>&1 || true; }

# Once per run: the pointer never lands in a shot (hidden in the sandbox's
# own compositor) and DP-2 is focused.
cal_world_init() {
  sbx hyprctl eval 'hl.config({ cursor = { invisible = true } })' >/dev/null
  sbx hyprctl dispatch 'hl.dsp.focus({ monitor = "DP-2" })' >/dev/null
}

# Buttons let go; the app, views, bubbles and the sandbox's windows closed; the clock at the
# fixture's morning; isladevstate reset (prefs, reduced motion); the
# notifications cleared; the store reset (fresh fake helper, both
# accounts, live state cleared) and synced; the pointer parked at
# 1280,1000; then scenes/base.steps.
cal_world_reset() {
  local fn line mon
  step_release_all
  # The app keeps its ViewState between openings: search, popover and sheet closed first.
  for fn in closeSearch closePopover closeSheet; do cal_quiet isladevcalendar call view "$fn" " [true]"; done
  for fn in closeCalendar closeLauncher closeWhatsApp closeSlack closeSpotify closeFiles; do cal_quiet isla "$fn"; done
  cal_close_windows
  for mon in DP-4 DP-2; do
    cal_quiet isladevbubble close "$mon"
    cal_quiet isladevbubble merge "$mon" calendar
    sbx hyprctl dispatch "hl.dsp.focus({ monitor = \"$mon\" })" >/dev/null
    cal_quiet isla glanceClose
    cal_quiet isla glanceHome
  done
  cal_quiet isladevclock set "${cal_base}T09:52:00"
  cal_quiet isladevstate reset
  cal_quiet isladevpanel clearHistory
  cal_quiet isladevcalendar reset
  sbx move 1280 1000
  # A store that never gets back to "ok" (its helper lost) is recovered by restarting the shell.
  if ! cal_until calendarStatus ok 15000; then
    echo "  ! world: the store stayed down, restarting the shell" >&2
    sbx restart >/dev/null 2>&1
    cal_alive
    cal_quiet isladevclock set "${cal_base}T09:52:00"
    cal_until calendarStatus ok 20000
  fi
  while IFS= read -r -u 6 line; do cal_step "$line"; done 6<"$cal_world_dir/scenes/base.steps"
  [ ${#step_errors[@]} -eq 0 ] || echo "  ! world: ${step_errors[*]}" >&2
  step_errors=()
  sleep 0.8
}
