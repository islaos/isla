#!/usr/bin/env bash
# Writes the palette's rendered files atomically, then applies it live: Hyprland's borders and GTK's dconf keys.
#
# Usage: write-palette.sh MODE ACTIVE INACTIVE GTK [PATH TEXT]...
#   MODE light or dark; ACTIVE and INACTIVE the border colors (rgba(...))
#   or "" to leave Hyprland alone; GTK 1 to set its keys, else 0; then
#   pairs of a path under XDG_CONFIG_HOME and its text. Run by
#   shell/services/palette/PaletteWriter.qml, only while Isla owns the
#   palette.
set -uo pipefail

mode=$1 active=$2 inactive=$3 gtk=$4
shift 4
config=${XDG_CONFIG_HOME:-$HOME/.config}

# A file whose text is already there is left alone: a rename gives it a
# new inode, and Hyprland's autoreload reloads the whole config when a
# sourced file is replaced (the reload this script never runs). Bash
# compares, so no cmp is needed on PATH.
while [ $# -ge 2 ]; do
  path=$config/$1
  if [ ! -f "$path" ] || [ "$(
    cat "$path"
    printf x
  )" != "$2"x ]; then
    mkdir -p "$(dirname "$path")"
    printf '%s' "$2" >"$path.isla-tmp" && mv -f "$path.isla-tmp" "$path"
  fi
  shift 2
done

# Live, without `hyprctl reload`, which would reset every runtime option.
if [ -n "$active" ] && command -v hyprctl >/dev/null; then
  hyprctl eval "hl.config({ general = { col = { active_border = '$active', inactive_border = '$inactive' } } })" >/dev/null
fi

# GTK 3 apps take the theme by name; libadwaita and the portal follow the
# color scheme.
if [ "$gtk" = 1 ] && command -v dconf >/dev/null; then
  if [ "$mode" = light ]; then
    dconf write /org/gnome/desktop/interface/gtk-theme "'adw-gtk3'"
    dconf write /org/gnome/desktop/interface/color-scheme "'prefer-light'"
  else
    dconf write /org/gnome/desktop/interface/gtk-theme "'adw-gtk3-dark'"
    dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'"
  fi
fi

# Terminals and editors read their file on their next start or config
# reload: signalling them by name would reach processes outside this
# session (the sandbox shares the user's).
exit 0
