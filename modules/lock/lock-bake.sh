# isla-lock-bake: the lock screen's backdrop for one screen, its wallpaper blurred 26 px once into $XDG_CACHE_HOME/isla/lock-SCREEN-KEY.png, redone only when the wallpaper or the screen's size changes.
# shellcheck shell=bash
#
# Usage: isla-lock-bake SCREEN WALLPAPER WIDTH HEIGHT (the screen's size in
# logical pixels). The island runs it as the wallpaper or the monitors
# change, so the lock finds it ready; the lock runs it as it starts, which
# returns at once when the bake is current and bakes on a miss. Prints the
# PNG's path.
#
# The picture is cropped to the screen's shape and kept at a quarter of its
# size: a 26 px blur (CSS's blur radius, its standard deviation) leaves
# nothing finer, so it blurs at 6.5 px there and the lock scales it up.
# The key (wallpaper path, its mtime and size, the screen's size) is
# hashed into the file's name, so the island and a lock baking at once
# never read each other's half: each writes a temporary name and moves it
# into place, and a different key is a different file. The three newest
# per screen are kept, the rest pruned, so a lock that still asks for the
# wallpaper before a change finds its picture.

screen=${1:?screen} wallpaper=${2:?wallpaper} width=${3:?width} height=${4:?height}
cache=${XDG_CACHE_HOME:-$HOME/.cache}/isla

[ -f "$wallpaper" ] || {
  echo "isla-lock-bake: no wallpaper at $wallpaper" >&2
  exit 1
}
key=$(printf '%s %s %sx%s' "$wallpaper" "$(stat -c '%Y %s' -- "$wallpaper")" "$width" "$height" | sha256sum | cut -c1-16)
out=$cache/lock-$screen-$key.png
if [ -f "$out" ]; then
  echo "$out"
  exit 0
fi

mkdir -p "$cache"
w=$(((width + 3) / 4)) h=$(((height + 3) / 4))
tmp=$(mktemp "$cache/.lock-$screen.XXXXXX.png")
trap 'rm -f "$tmp"' EXIT
nice -n 19 "${ISLA_MAGICK:-magick}" "${wallpaper}[0]" -resize "${w}x$h^" -gravity center -extent "${w}x$h" \
  -blur 0x6.5 -strip "$tmp"
mv -f "$tmp" "$out"
find "$cache" -maxdepth 1 -name "lock-$screen-????????????????.png" -printf '%T@ %p\n' | sort -rn | tail -n +4 | cut -d' ' -f2- |
  while IFS= read -r old; do rm -f -- "$old"; done
echo "$out"
