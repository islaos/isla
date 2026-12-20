# shellcheck shell=bash
# The recorder's selection helpers: the region slurp snaps to windows (pick) and the focused monitor.
# Sourced by record.sh, which owns `dir` and the run's fields.

monitors() {
  hyprctl monitors -j 2>/dev/null
}

pick() {
  local mons ws geom x y
  mons=$(monitors) || exit 11
  ws=$(jq -c 'map(.activeWorkspace.id)' <<<"$mons")
  # The windows on screen as boxes slurp snaps to, as grimblast's area.
  geom=$(hyprctl clients -j 2>/dev/null |
    jq -r --argjson ws "$ws" '.[] | select(.workspace.id as $w | $ws | index($w))
      | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' |
    slurp -f '%wx%h+%x+%y' 2>/dev/null) || exit 10
  [ -n "$geom" ] || exit 10
  IFS='+' read -r _ x y <<<"$geom"
  printf '%s %s\n' "$geom" "$(jq -r --argjson x "$x" --argjson y "$y" '
    map(select(.x <= $x and $x < .x + .width / .scale and .y <= $y and $y < .y + .height / .scale))
    | .[0].name // ""' <<<"$mons")"
}

focused() {
  monitors | jq -r '.[] | select(.focused) | .name'
}
