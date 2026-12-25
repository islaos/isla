# isla-launch COMMAND [ARG...]: focuses the open window of the app a command starts, or starts it.
# shellcheck shell=bash
# The app is the desktop entry whose Exec, minus field codes, is exactly the
# command: a desktop action such as "New Window" has another Exec, so it always
# starts. A window kept on a "special:minimized" workspace comes back to the
# current one. The app gets a systemd scope of its own, so a restart of the
# island does not take it down.

# The first such entry, in XDG order: the desktop id, a tab and the StartupWMClass.
# An entry that cannot be read (a dangling link) is skipped; quotes go, as the
# command comes already split.
# shellcheck disable=SC2016 # awk's own variables
MATCH='
  BEGINFILE { if (ERRNO != "") nextfile; section = ""; line = ""; wm = "" }
  /^\[/ { section = $0; next }
  section == "[Desktop Entry]" && /^Exec=/ && line == "" { line = substr($0, 6) }
  section == "[Desktop Entry]" && /^StartupWMClass=/ { wm = substr($0, 16) }
  ENDFILE {
    gsub(/%[a-zA-Z]|"/, "", line); gsub(/[ \t]+/, " ", line); gsub(/^ | $/, "", line)
    if (line == cmd) {
      n = split(FILENAME, path, "/"); id = path[n]; sub(/\.desktop$/, "", id)
      print id "\t" wm; exit
    }
  }'

# The most recently focused window of that class, as JSON, or nothing.
# shellcheck disable=SC2016 # jq's own variables
WINDOW='
  [.[] | select([.class, .initialClass] | map(ascii_downcase)
    | any(. == ($id | ascii_downcase) or ($wm != "" and . == ($wm | ascii_downcase))))]
  | sort_by(.focusHistoryID) | .[0] // empty'

entry_of() {
  local roots root dirs=()
  IFS=: read -ra roots <<<"${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
  for root in "${roots[@]}"; do
    if [ -d "$root/applications" ]; then dirs+=("$root/applications"); fi
  done
  [ "${#dirs[@]}" -gt 0 ] || return 0
  find -H "${dirs[@]}" -maxdepth 1 -name '*.desktop' -print0 2>/dev/null | xargs -0 -r gawk -v cmd="$1" "$MATCH"
}

focus() {
  local addr workspace
  addr=$(jq -r .address <<<"$1")
  if [[ "$(jq -r .workspace.name <<<"$1")" == special:minimized* ]]; then
    workspace=$(hyprctl activeworkspace -j | jq -r .id)
    hyprctl dispatch "hl.dsp.window.move({ workspace = \"$workspace\", follow = false, window = \"address:$addr\" })" >/dev/null
  fi
  hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null
}

[ "$#" -gt 0 ] || {
  echo "usage: isla-launch COMMAND [ARG...]" >&2
  exit 2
}

IFS=$'\t' read -r id wm <<<"$(entry_of "$*")" || true
if [ -n "$id" ]; then
  window=$(hyprctl clients -j | jq -c --arg id "$id" --arg wm "$wm" "$WINDOW") || window=""
  if [ -n "$window" ]; then
    focus "$window"
    exit 0
  fi
fi

# A scope runs the app in the foreground: detached, so this exits at once.
setsid systemd-run --user --scope --collect --quiet -- "$@" >/dev/null 2>&1 &
