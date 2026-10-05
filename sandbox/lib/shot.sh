# isla-sandbox shot: grim of a sandbox monitor, or of a region relative to
# that monitor's top left corner.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

cmd_shot() {
  need_sandbox
  local monitor file geom="" m mx my
  case $# in
  2) monitor=$1 file=$2 ;;
  3) monitor=$1 geom=$2 file=$3 ;;
  *) die "usage: $prog shot MONITOR [\"x,y wxh\"] FILE" ;;
  esac
  if [ -z "$geom" ]; then
    in_sandbox grim -o "$monitor" "$file"
    return
  fi
  m=$(in_sandbox hyprctl monitors -j | jq -r --arg n "$monitor" '.[] | select(.name == $n) | "\(.x) \(.y)"')
  [ -n "$m" ] || die "no monitor $monitor"
  mx=${m% *} my=${m#* }
  [[ $geom =~ ^(-?[0-9]+),(-?[0-9]+)\ ([0-9]+)x([0-9]+)$ ]] || die "geometry is \"x,y wxh\""
  in_sandbox grim -g "$((mx + BASH_REMATCH[1])),$((my + BASH_REMATCH[2])) ${BASH_REMATCH[3]}x${BASH_REMATCH[4]}" "$file"
}
