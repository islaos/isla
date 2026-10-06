# isla-share-picker: xdg-desktop-portal-hyprland's screen share picker, the island's own (pickShare) or hyprland-share-picker.
# shellcheck shell=bash
#
# xdph runs it once per ScreenCast session with XDPH_WINDOW_SHARING_LIST
# set and `--allow-token` when restore tokens are on by default, and reads
# "[SELECTION]<flags>/screen:<output>", "/window:<handle>" or
# "/region:<output>@x,y,w,h" from stdout; anything else cancels.
#
# The island shows the picker (shell/share/SharePickerView.qml): this script
# makes a FIFO, hands its path and the window list to the running shell
# over IPC, and waits for one line on it: "screen:<output>",
# "window:<handle>", "region" (slurp draws the rubber band here) or an
# empty line for cancel. With no island running, hyprland-share-picker asks.
#
# QtWebEngine (the island's Slack) opens three sessions for one
# getDisplayMedia, two for the source lists it builds and one for the
# capture, so the picker would come up three times; the first answer,
# cancel included, is given again to whatever asks in the next 8 seconds.
# Any other app's share starts with a fresh picker.
#
# ISLA_QS is the qs command (ISLA_QS_DEFAULT, the module's, else
# `qs -c isla`); point it at another Quickshell, e.g. isla-sandbox's.

flags=""
for arg in "$@"; do
  if [ "$arg" = --allow-token ]; then flags=r; fi
done
last="${XDG_RUNTIME_DIR:-/tmp}/isla-share-picker"
# How long the island's picker may stay open before the share gives up.
wait_seconds=${ISLA_SHARE_TIMEOUT:-300}

if [ -f "$last" ] && [ $(($(date +%s) - $(stat -c %Y "$last"))) -lt 8 ]; then
  cat "$last"
  exit 0
fi

read -ra qs <<<"${ISLA_QS:-${ISLA_QS_DEFAULT:-qs -c isla}}"
dir=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/isla-share.XXXXXX")
fifo="$dir/answer"
answered=0
cleanup() {
  # Gave up (timeout, killed): close the island's picker for this request.
  if [ "$answered" = 0 ]; then
    "${qs[@]}" ipc call isla cancelShare "$fifo" >/dev/null 2>&1 || true
  fi
  rm -rf "$dir"
}
trap cleanup EXIT
mkfifo "$fifo"
# Held open read-write, so the island's write never blocks and no answer
# is lost before the read below starts.
exec 3<>"$fifo"

# The island's answer as xdph's selection line; empty for cancel.
selection() {
  local answer out x y w h
  answer=$1
  case "$answer" in
    screen:?* | window:?*)
      printf '[SELECTION]%s/%s\n' "$flags" "$answer"
      ;;
    region)
      read -r out x y w h < <(slurp -f '%o %X %Y %W %H' 2>/dev/null) || true
      if [ -n "${h:-}" ]; then
        printf '[SELECTION]%s/region:%s@%s,%s,%s,%s\n' "$flags" "$out" "$x" "$y" "$w" "$h"
      fi
      ;;
  esac
}

if [ "$("${qs[@]}" ipc call isla pickShare "$fifo" "${XDPH_WINDOW_SHARING_LIST:-}" 2>/dev/null)" = shown ]; then
  answer=""
  if read -r -t "$wait_seconds" answer <&3; then
    answered=1
  fi
  out=$(selection "$answer")
else
  answered=1
  out=$(hyprland-share-picker "$@" | grep -o '\[SELECTION\].*' | tail -n 1) || true
fi

# xdph reads the selection up to the newline.
printf '%s\n' "$out" >"$last"
cat "$last"
