# isla-sandbox copies from the real XDG dirs: the theme and look the island
# reads, with --with-logins the web app profiles and the Spotify client id,
# and with --with-spotify-login the Spotify token.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

user_config=$HOME/.config
user_state=$HOME/.local/state
user_data=$HOME/.local/share

# Copy (never share: two QtWebEngine processes on one profile corrupt it)
# a file or directory from the real XDG dirs into the sandbox.
copy_in() {
  local from=$1 to=$2
  [ -e "$from" ] || return 0
  mkdir -p "$(dirname "$to")"
  cp -rL "$from" "$to"
  chmod -R u+w "$to"
}

# The theme and the look the island reads, and Noctalia's cached community
# palettes (the palette writer's Community source).
copy_look() {
  local k
  for k in isla/colors.json isla/weather.json fontconfig gtk-3.0/settings.ini gtk-4.0/settings.ini; do
    copy_in "$user_config/$k" "$sandbox/config/$k"
  done
  copy_in "$user_state/noctalia/community-palettes" "$sandbox/state/noctalia/community-palettes"
}

copy_logins() {
  copy_in "$user_data/isla/whatsapp" "$sandbox/data/isla/whatsapp"
  copy_in "$user_data/isla/slack" "$sandbox/data/isla/slack"
  copy_in "$user_data/isla/discord" "$sandbox/data/isla/discord"
  copy_in "$user_data/isla/telegram" "$sandbox/data/isla/telegram"
  copy_in "$user_config/isla/spotify.json" "$sandbox/config/isla/spotify.json"
  # Chromium's profile locks belong to the live copy.
  find "$sandbox/data/isla" \( -name 'Singleton*' -o -name lockfile \) -delete 2>/dev/null || true
}

# The Spotify token, which the sandbox must never refresh: Spotify rotates
# the refresh token on use and revokes the live one. start passes
# ISLA_SPOTIFY_NO_REFRESH=1, so expiry signs the sandbox out instead.
copy_spotify_login() {
  copy_in "$user_state/isla/spotify-token.json" "$sandbox/state/isla/spotify-token.json"
  copy_in "$user_config/isla/spotify.json" "$sandbox/config/isla/spotify.json"
}
