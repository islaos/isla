# isla-clip-store: what `wl-paste --watch` runs on every clipboard change. Stores the selection in cliphist (200 items), notes when each id was copied, and drops a copy its app clears again soon after.
# shellcheck shell=bash
#
# `isla-clip-store text` runs under the plain watcher, `isla-clip-store
# image` under `wl-paste --type image`. wl-paste says what changed in
# CLIPBOARD_STATE:
# - sensitive: the copying app marked it as a secret
#   (x-kde-passwordManagerHint: KeePassXC, Bitwarden's desktop app,
#   Firefox's saved passwords). Nothing is stored.
# - nil: the clipboard is empty (the copying app exited, a watcher
#   started). Nothing is stored, and the newest item keeps its time.
# - clear: an explicit clear (wl-copy --clear; Hyprland 0.56 sends the
#   watcher nothing for it).
# - data: something was copied.
#
# Password managers that send no hint can clear the clipboard a while
# after a copy instead: Bitwarden's browser extension, in Chrome, writes
# exactly one NUL byte once its "Clear clipboard" delay is up (and only
# while the clipboard still holds what it copied). That setting defaults
# to Never: this only helps once the user turns it on. So the plain
# watcher treats an explicit clear, or a copy of exactly one NUL byte,
# within 6 min of the copy before it (Bitwarden's longest delay is 5 min),
# as that app taking its copy back: the item it stored leaves the history,
# and the clear itself is never stored. An empty copy (Bitwarden's
# desktop app, which also sends the hint) never drops anything.
# `clipboard-last` remembers the copy only while it is the clipboard's
# latest change; any other change forgets it, so a hinted copy and its
# clear never touch the item before them, and any copy after the password
# (a TOTP code, say) leaves the password in the history.
#
# The Settings app's Clipboard and privacy writes two switches into
# Isla's state.json: `clipHistory` false stores nothing at all, and
# `clipSkipSecrets` false stores a hinted (sensitive) copy like any other.
# A missing file or key keeps them on.

mode=${1:-text}
state="${XDG_STATE_HOME:-$HOME/.local/state}/isla"
times="$state/clipboard-times"
last="$state/clipboard-last"
window=360

history=true
skip_secrets=true
if [ -r "$state/state.json" ]; then
  read -r history skip_secrets < <(jq -r '[(.clipHistory != false), (.clipSkipSecrets != false)] | @tsv' "$state/state.json" 2>/dev/null || echo "true true") || true
fi
history=${ISLA_CLIP_HISTORY:-$history}
skip_secrets=${ISLA_CLIP_SKIP_SECRETS:-$skip_secrets}
[ "$history" = false ] && exit 0

# The plain watcher's last stored copy leaves the history, if recent.
forget() {
  local id at
  [ -f "$last" ] || return 0
  read -r id at <"$last" || true
  rm -f "$last"
  if [ -n "$id" ] && [ $(($(date +%s) - ${at:-0})) -le "$window" ]; then
    printf '%s\n' "$id" | cliphist delete
  fi
}

case "${CLIPBOARD_STATE:-data}" in
sensitive | nil)
  if [ "$CLIPBOARD_STATE" = nil ] || [ "$skip_secrets" != false ]; then
    [ "$mode" = image ] || rm -f "$last"
    exit 0
  fi
  ;;
clear)
  [ "$mode" = image ] || forget
  exit 0
  ;;
esac

umask 077
tmp=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/isla-clip-store.XXXXXX")
trap 'rm -f "$tmp"' EXIT
cat >"$tmp"

# Exactly one NUL byte: Bitwarden's clear in Chrome. Never stored, even
# when it is too late to drop the copy before it.
if [ "$mode" = text ] && [ "$(wc -c <"$tmp")" -eq 1 ] && [ "$(od -An -tx1 "$tmp" | tr -d ' \n')" = 00 ]; then
  forget
  exit 0
fi

# The newest id, before and after the store: the same one means cliphist
# stored nothing (whitespace alone, over 5 MB), so nothing gets a time or
# counts as the latest copy. A copy cliphist already had gets a new id.
# The whole list is read (awk never exits early): an early close would
# end cliphist with SIGPIPE, which pipefail turns into a failure; an empty
# history makes `list` fail, which is no id.
top() {
  { cliphist list 2>/dev/null || true; } | awk -F '\t' 'NR == 1 { print $1 }'
}
before=$(top)
cliphist -max-dedupe-search 20 -max-items 200 store <"$tmp"
id=$(top)
if [ -z "$id" ] || [ "$id" = "$before" ]; then
  [ "$mode" = image ] || rm -f "$last"
  exit 0
fi

mkdir -p "$state"
now=$(date +%s)
printf '%s %s\n' "$id" "$now" >>"$times"
[ "$mode" = image ] || printf '%s %s\n' "$id" "$now" >"$last"
# Past 400 lines the times file keeps its last 200, the history's cap.
if [ "$(wc -l <"$times")" -gt 400 ]; then
  tail -n 200 "$times" >"$times.new" && mv "$times.new" "$times"
fi
