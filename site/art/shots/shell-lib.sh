# The steps of shell.sh, sourced by it: it sets $here, $root, $out, $tmp and $dir.
# shellcheck shell=bash disable=SC2154

box() { isla-sandbox -s "$dir" "$@"; }
ipc() { box qs ipc call "$@" >/dev/null; }
built() { nix build --no-link --print-out-paths --max-jobs 2 --cores 4 "$@" 2>/dev/null; }

# Starts the sandbox on this checkout's shell, with a HOME of its own.
boot() {
  local path native mail system
  path=$(built --inputs-from "$root" nixpkgs#foot nixpkgs#imv nixpkgs#matugen | grep -v -- -man | sed 's|$|/bin|' | paste -sd:)
  native=$(built "$root#isla-native")
  mail=$(built "$root#isla-mail")
  system=$(built "$root#isla-system")
  mkdir -p "$tmp/home"
  eval "$(ISLA_DEV=1 ISLA_WALLPAPER=1 ISLA_PALETTE_WRITER=1 ISLA_MATUGEN="$(echo "$path" | tr : '\n' | grep matugen)/matugen" \
    isla-sandbox start "$root/shell" --with-system-fakes --env "HOME=$tmp/home" --env "PATH=$path:$PATH" \
    --env "QML_IMPORT_PATH=$native/lib/qt-6/qml" --env "ISLA_SYSTEM_BIN=$system/bin/isla-system" \
    --env "ISLA_MAIL_BIN=$mail/bin/isla-mail" --env "ISLA_MAIL_FIXTURE=$root/packages/isla-mail/fixtures/mock.json" \
    --env LC_ALL= --env LC_MESSAGES=C.UTF-8 | grep '^export ISLA_SANDBOX=')"
  dir=$ISLA_SANDBOX
}

# A 1280x800 screen at scale 2, and the site's own art as the wallpapers.
desk() {
  local art=$root/site/assets/img/respiro tone
  mkdir -p "$dir/wallpapers"
  for tone in light:day dark:night; do
    magick "$art/horizon-${tone%:*}-2400.webp" -resize x1200 -gravity center -crop 1920x1200+0+0 +repage "$dir/wallpapers/bay-${tone#*:}.png"
    magick "$art/aerial-${tone%:*}-isle-1600.webp" -resize x1000 -gravity center -crop 1600x1000+0+0 +repage "$dir/wallpapers/isle-${tone#*:}.png"
    magick "$art/horizon-${tone%:*}-2400.webp" -crop 1200x750+120+150 +repage "$dir/wallpapers/rocks-${tone#*:}.png"
    magick "$art/try-${tone%:*}-1200.webp" -crop 1200x660+0+60 +repage "$dir/wallpapers/shore-${tone#*:}.png"
  done
  box hyprctl eval 'hl.monitor({ output = "DP-2", mode = "2560x1600@60", position = "0x0", scale = 2 })' >/dev/null
  # One screen: the overview draws no thumbnails for the second headless output.
  box hyprctl eval 'hl.monitor({ output = "DP-4", disabled = true })' >/dev/null
  # The software pointer would be drawn into every shot.
  box hyprctl eval 'hl.config({ cursor = { invisible = true } })' >/dev/null
  box restart >/dev/null
  sleep 8
}

open_text() {
  box run sh "$here/desk/open.sh" "$@" >/dev/null
  sleep 1
}

windows_first() {
  open_text 1 "Release notes" notes light
  open_text 1 "Build log" build dark
  open_text 3 "Trip plan" trip light
  sleep 2
}

windows_rest() {
  box hyprctl dispatch "hl.dsp.exec_cmd([[imv -w Photos $dir/wallpapers/isle-day.png]], { workspace = '2 silent' })" >/dev/null
  sleep 1
  open_text 4 "Server log" server dark
  sleep 2
  # The first overview has not captured Photos yet: open it once and throw it away.
  ipc isla-overview open
  sleep 6
  ipc isla-overview close
}

set_theme() { # light|dark
  local want=$1 wall=day
  [ "$want" = light ] || wall=night
  box qs ipc call isla-theme status | grep -q "\"mode\":\"$want\"" || ipc isla-theme toggle
  ipc isla-wallpaper set "$dir/wallpapers/bay-$wall.png" ""
  sleep 4
}

# A screenshot of DP-2 cut to WxH+X+Y and written at most $3 pixels wide.
grab() { # file geometry width
  box shot DP-2 "$tmp/shot.png" >/dev/null
  magick "$tmp/shot.png" -crop "$2" +repage -resize "$3x>" -quality 74 "$1"
}

# The same, as a panel hanging from the top: the bottom corners cut to the island's radius.
grab_island() { # file geometry width
  local size=${2%%+*}
  box shot DP-2 "$tmp/shot.png" >/dev/null
  magick "$tmp/shot.png" -crop "$2" +repage \
    \( -size "$size" xc:black -fill white -draw "roundrectangle 0,-62 $((${size%x*} - 1)),$((${size#*x} - 1)) 62,62" \) \
    -alpha off -compose copy_opacity -composite -compose over -resize "$3x>" -quality 80 -define webp:alpha-quality=90 "$1"
}
