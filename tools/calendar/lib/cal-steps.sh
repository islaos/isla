# Isla calendar scene steps: the calendar's own step words on top of tools/gestures/lib/steps.sh, and its whole-monitor shots.
# Sourced after tools/gestures/lib/steps.sh (its step_* globals and sbx); step_errors is its global.
# shellcheck shell=bash disable=SC2034,SC2154
#
# Steps added (the gestures ones still work: ipc, glance, move, click, key, type, wait, ...):
#   at D H M [S]          the island's time (isladevclock set): fixture day D (0 = base) at H:M:S
#   helper CMD [JSON]     a fake helper request (fakeState, fakeOffline, fakeGoa, fakeInvite, fakeDelay)
#   view FN [JSON]        the app's ViewState on DP-2: calls FN(args) or sets the property FN
#   call NAME FN [JSON]   the same on another registered item (card, form, accounts, ...)
#   act FN [JSON]         Calendar.FN(args), the island contract's actions
#   store FN [JSON]       CalendarStore.FN(args) (setConnected, setDefault, refresh, ...)
#   speed X               the island's time runs X times faster (1 stops)
#   bubble                the calendar glance buds into a bubble on DP-2 (isladevbubble detach)
#   until WHAT VALUE [MS] waits (default 8000 ms) until isladevcalendar status has WHAT == VALUE
#                         (WHAT: status, calendarStatus, meeting phase as "meeting")
#   shot                  DP-2 whole (2560x1440) to $step_out/shell-$step_id.png
#   twomon                the mock's sys-monitors desk: DP-2's and DP-4's top centres side by side
# JSON is an array of arguments (one value alone is wrapped; helper takes one object); "@Title[#day]"
# is that event's id, "date:YYYY-MM-DD[THH:MM]" a Date, "ms:..." the same in ms (SceneDev.qml).

cal_base=${ISLA_CALENDAR_BASE:-2026-10-06}

# The island's time: fixture day D at H:M:S.
cal_at() {
  local t
  t=$(date -d "$cal_base +$1 days $2:$3:${4:-0}" +%Y-%m-%dT%H:%M:%S) || {
    step_fail "at: bad time $*"
    return
  }
  cal_ipc isladevclock set "$t"
}

# An IPC call whose answer must be ok, sent or a value (not "no ..." or an error); a failure keeps
# the answer's first line.
cal_ipc() {
  local out
  if ! out=$(sbx qs ipc call "$@" 2>&1) || [[ $out =~ (not found|No running|arguments provided|^Error|^no |^bad ) ]]; then
    out=${out%%$'\n'*}
    step_fail "$*: ${out:0:160}"
    return 1
  fi
  [ -z "$out" ] || [ "$out" = ok ] || [ "$out" = sent ] || echo "    $out" >&2
}

cal_status() { sbx qs ipc call isladevcalendar status 2>/dev/null; }

# Closes every sandbox window (Join opens the Meet link in the sandbox's browser, over the desk;
# every shot calls it, the window maps late).
cal_close_windows() {
  local addr
  while read -r addr; do
    sbx hyprctl dispatch "hl.dsp.window.close({ window = \"address:$addr\" })" >/dev/null
  done < <(sbx hyprctl clients -j | python3 -c 'import json,sys; [print(c["address"]) for c in json.load(sys.stdin) if c.get("mapped")]')
}

# True when the sandbox's shell answers the calendar dev IPC, waiting up to MS (default 60000) for
# a reload (Quickshell reloads on every file change) to finish.
cal_alive() {
  local end=$(($(date +%s) + ${1:-60000} / 1000))
  until [[ $(cal_status) == \{* ]]; do
    [ "$(date +%s)" -lt "$end" ] || return 1
    sleep 2
  done
}

# until WHAT VALUE [MS]
cal_until() {
  local what=$1 want=$2 ms=${3:-8000} got="" end
  end=$(($(date +%s%N) / 1000000 + ms))
  while [ "$(($(date +%s%N) / 1000000))" -lt "$end" ]; do
    got=$(cal_status | python3 -c 'import json,sys
try: s = json.load(sys.stdin)
except ValueError: s = {}
v = s.get(sys.argv[1], "")
print(v.split(" ")[0] if sys.argv[1] == "meeting" else v)' "$what")
    [ "$got" = "$want" ] && return 0
    sleep 0.2
  done
  step_fail "until $what $want: still '$got' after $ms ms"
  return 1
}

# DP-2 and DP-4 top centres at 1:1 on a 2560x1440 desk, where the mock's
# sys-monitors scene draws them (1220x760 frames at 40,70 and 1300,70).
cal_twomon() {
  local file=$1 tmp
  tmp=$(mktemp -d)
  if sbx shot DP-2 "670,0 1220x760" "$tmp/a.png" && sbx shot DP-4 "350,0 1220x760" "$tmp/b.png"; then
    magick -size 2560x1440 xc:'#1b1d26' "$tmp/a.png" -geometry +40+70 -composite \
      "$tmp/b.png" -geometry +1300+70 -composite "$file" || step_fail "twomon: compose failed"
  else
    step_fail "twomon: shot failed"
  fi
  rm -rf "$tmp"
}

# Replaces lib/steps.sh's shot for this run only: the calendar compares whole monitors.
step_shot() {
  local file="$step_out/shell-$step_id.png"
  mkdir -p "$step_out"
  cal_close_windows
  sleep 0.3
  if [ "$1" = twomon ]; then
    cal_twomon "$file"
    return
  fi
  sbx shot DP-2 "0,0 2560x1440" "$file" || step_fail "shot failed"
}

# Plays one line: a calendar word, else lib/steps.sh's step_run.
cal_step() {
  local line=$1
  local -a w
  [[ $line =~ ^[[:space:]]*(#|$) ]] && return 0
  mapfile -t w < <(xargs printf '%s\n' <<<"$line")
  case ${w[0]} in
  at) cal_at "${w[@]:1}" ;;
  helper) cal_ipc isladevcalendar request "${w[1]}" " ${w[2]:-"{}"}" ;;
  view) cal_ipc isladevcalendar call view "${w[1]}" " ${w[2]:-}" ;;
  call) cal_ipc isladevcalendar call "${w[1]}" "${w[2]}" " ${w[3]:-}" ;;
  act) cal_ipc isladevcalendar act "${w[1]}" " ${w[2]:-}" ;;
  store) cal_ipc isladevcalendar store "${w[1]}" " ${w[2]:-}" ;;
  speed) cal_ipc isladevcalendar speed "${w[1]}" ;;
  bubble) cal_ipc isladevbubble detach DP-2 calendar ;;
  closewindows) cal_close_windows ;;
  until) cal_until "${w[@]:1}" ;;
  *) step_run "$line" ;;
  esac
}
