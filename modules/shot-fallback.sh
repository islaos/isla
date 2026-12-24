#!/usr/bin/env bash
# The screenshot keys while the island is down: `arm` binds them to grimblast here, `disarm` gives them back to Capture's events, and `area`, `output` or `active` take the shot (copied, and saved to Pictures/Screenshots).
#
# Usage: isla-shot-fallback arm|disarm|area|output|active
#
# quickshell.service runs `arm` after the island stops (ExecStopPost: a
# crash, a kill, a stop), and the island runs `disarm` once its QML is up
# (Capture.start, through ISLA_SHOT_FALLBACK),
# so a key press costs no process while the island runs: Hyprland's custom
# event goes straight to it. Neither touches anything but these four
# binds, through the running Hyprland's `eval`; a config reload puts
# back modules/hyprland.lua's own (the events), which the binds below
# must match. A frozen island still holds them: Ctrl+Alt+Backspace
# (docs/freeze.md).
set -u

self=$(readlink -f "$0")

# The keys of each shot, `;` between them: Nix sets these when
# modules.isla.keybinds changes them (empty: no key).
area=${ISLA_SHOT_AREA-SUPER + SHIFT + S;Print}
output=${ISLA_SHOT_OUTPUT-SHIFT + Print}
active=${ISLA_SHOT_ACTIVE-ALT + Print}

# The keys, Capture's event words, and the fallback's mode.
keys=()
add() {
  local list=() key
  IFS=';' read -ra list <<<"$1"
  for key in "${list[@]}"; do
    keys+=("$key|$2|$3")
  done
}
add "$area" 'isla-capture open screenshot' area
add "$output" 'isla-capture shot monitor' output
add "$active" 'isla-capture shot window' active

rebind() {
  local lua="" entry key words mode
  for entry in "${keys[@]}"; do
    IFS='|' read -r key words mode <<<"$entry"
    lua+="hl.unbind('$key'); "
    if [ "$1" = arm ]; then
      lua+="hl.bind('$key', hl.dsp.exec_cmd('$self $mode')); "
    else
      lua+="hl.bind('$key', hl.dsp.event('$words')); "
    fi
  done
  [ -z "$lua" ] || hyprctl eval "$lua" >/dev/null
}

shot() {
  local dir file freeze=()
  dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
  mkdir -p "$dir" || exit 1
  file="$dir/Screenshot from $(date '+%Y-%m-%d %H-%M-%S').png"
  [ "$1" = area ] && freeze=(--freeze)
  grimblast "${freeze[@]}" copysave "$1" "$file" >/dev/null
}

case "${1:-}" in
arm | disarm) rebind "$1" ;;
area | output | active) shot "$1" ;;
*)
  echo "usage: isla-shot-fallback arm|disarm|area|output|active" >&2
  exit 2
  ;;
esac
