#!/usr/bin/env bash
# The screen recorder's runner: a region from slurp, gpu-screen-recorder started detached in a unit of its own (or its own session), stopped with SIGINT, and its state as JSON.
#
# Usage:
#   record.sh pick                 a region, "WxH+X+Y MONITOR" (10: cancelled)
#   record.sh focused              the focused monitor's name
#   record.sh start TARGET MONITOR AUDIO [CURSOR] [FOLDER]
#                                  TARGET is a monitor name or WxH+X+Y, AUDIO
#                                  none, mic, system or both (1 and 0, the
#                                  old MIC flag, read as mic and none),
#                                  CURSOR yes (default) or no, FOLDER where
#                                  the file goes (default below); prints
#                                  the state once it records (11: failed
#                                  to start, 12: one runs)
#   record.sh stop                 SIGINT to the recording, then waits for it
#                                  to save; prints the final state
#   record.sh status               the state while a recording runs, else ""
#   record.sh wait                 blocks until the recording ends (no CPU:
#                                  a lock), then prints the final state
#   record.sh run ...              the recording itself (start runs it)
#
# State, under $XDG_RUNTIME_DIR/isla/recorder: `pid` (the runner), `lock`
# (held by the runner and the recorder as long as either lives), `log`
# (the recorder's output) and `state.json`: { state: "recording", "saved",
# "ended" (stopped by itself, a file kept) or "failed", file, monitor,
# region, target, audio, started, ended, error }.
#
# Audio is one track: the default input (mic), the default output (system:
# what the speakers play), or both mixed (gpu-screen-recorder's
# "default_output|default_input").
#
# The runner lives outside the island: a transient user unit when a user
# manager runs (systemd-run, so restarting quickshell.service leaves it),
# else its own session (setsid). Files go to FOLDER, else $XDG_VIDEOS_DIR/Isla
# or ~/Videos/Isla. ISLA_GSR replaces gpu-screen-recorder only inside an
# isla-sandbox (ISLA_SANDBOX_OWNED): tools/recorder/fake-gsr.sh.
set -u
self=$(readlink -f "$0")
dir="${XDG_RUNTIME_DIR:?}/isla/recorder"

locked() {
  [ -e "$dir/lock" ] && ! flock -n "$dir/lock" true
}

state() {
  [ -s "$dir/state.json" ] && cat "$dir/state.json"
}

# write STATE [ERROR]: the state file, atomically, from the run's fields.
write() {
  jq -n --arg state "$1" --arg error "${2:-}" --arg file "$file" --arg monitor "$monitor" \
    --argjson region "$region" --arg target "$target" --arg audio "$audio" --argjson started "$started" \
    --argjson ended "$(date +%s%3N)" \
    '{state: $state, file: $file, monitor: $monitor, region: ($region == 1), target: $target,
      audio: $audio, started: $started, ended: $ended, error: $error}' \
    >"$dir/state.json.tmp" && mv -f "$dir/state.json.tmp" "$dir/state.json"
}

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

# audio_choice NAME: the audio choice, the old MIC flag read as one;
# anything else is none.
audio_choice() {
  case $1 in
  mic | 1) echo mic ;;
  system | both) echo "$1" ;;
  *) echo none ;;
  esac
}

start() {
  local target=$1 monitor=$2 audio cursor=yes out file unit env=()
  audio=$(audio_choice "$3")
  [ "${4:-yes}" = no ] && cursor=no
  mkdir -p "$dir" || exit 11
  locked && exit 12
  out="${5:-${XDG_VIDEOS_DIR:-$HOME/Videos}/Isla}"
  mkdir -p "$out" || exit 11
  file="$out/Recording $(date '+%Y-%m-%d at %H.%M.%S').mp4"
  rm -f "$dir/state.json"
  if command -v systemd-run >/dev/null && systemctl --user show-environment >/dev/null 2>&1; then
    for v in PATH WAYLAND_DISPLAY XDG_RUNTIME_DIR HYPRLAND_INSTANCE_SIGNATURE DBUS_SESSION_BUS_ADDRESS \
      PULSE_SERVER PIPEWIRE_REMOTE XDG_VIDEOS_DIR; do
      [ -n "${!v:-}" ] && env+=("--setenv=$v")
    done
    unit="isla-recorder-$(date +%s)"
    systemd-run --user --quiet --collect --unit="$unit" -p KillSignal=SIGINT -p TimeoutStopSec=20 \
      "${env[@]}" bash "$self" run "$target" "$monitor" "$audio" "$file" "$cursor" >/dev/null 2>&1 || exit 11
  else
    setsid -f bash "$self" run "$target" "$monitor" "$audio" "$file" "$cursor" </dev/null >/dev/null 2>&1 || exit 11
  fi
  # The runner writes its state once the recorder is started.
  for _ in $(seq 50); do
    if [ -s "$dir/state.json" ]; then
      state
      [ "$(jq -r .state "$dir/state.json")" = recording ] && exit 0
      exit 11
    fi
    sleep 0.1
  done
  exit 11
}
# The runner ignores SIGINT when its parent did (a shell cannot trap a
# signal ignored on entry, and the island's processes start that way), so
# stop signals the recorder itself, which installs its own handler, and
# leaves `stopping` for the runner to read. A unit's stop (KillSignal
# SIGINT to the whole unit) reaches both.
run() {
  local gsr=gpu-screen-recorder child="" args
  target=$1 monitor=$2 audio=$3 file=$4 region=0 started=$(date +%s%3N)
  exec 9>"$dir/lock"
  flock -n 9 || exit 12
  rm -f "$dir/stopping"
  echo $$ >"$dir/pid"
  if [[ $target == *x*+*+* ]]; then
    region=1
    args=(-w region -region "$target")
  else
    args=(-w "$target")
  fi
  args+=(-f 60 -c mp4 -cursor "${5:-yes}" -o "$file")
  case $audio in
  mic) args+=(-a default_input) ;;
  system) args+=(-a default_output) ;;
  both) args+=(-a "default_output|default_input") ;;
  esac
  [ -n "${ISLA_SANDBOX_OWNED:-}" ] && [ -n "${ISLA_GSR:-}" ] && gsr=$ISLA_GSR
  trap ': >"$dir/stopping"; [ -n "$child" ] && kill -INT "$child" 2>/dev/null' INT TERM HUP
  "$gsr" "${args[@]}" >"$dir/log" 2>&1 &
  child=$!
  echo "$child" >"$dir/child"
  write recording
  # wait returns early for a trapped signal; the recorder is gone once
  # kill -0 fails.
  while :; do
    wait "$child"
    kill -0 "$child" 2>/dev/null || break
  done
  rm -f "$dir/pid" "$dir/child"
  # Saved once stopped, whatever status the recorder ends with. One
  # that ended by itself (a full disk, a monitor gone, a crash) with
  # frames on disk "ended": the file is kept and shown.
  local why
  why=$(grep -v '^\s*$' "$dir/log" | tail -n 1 | cut -c1-200)
  if [ -s "$file" ] && [ -e "$dir/stopping" ]; then
    write saved
  elif [ -s "$file" ]; then
    write ended "$why"
  else
    write failed "$why"
  fi
  rm -f "$dir/stopping"
}

stop() {
  locked || {
    state
    exit 0
  }
  : >"$dir/stopping"
  [ -s "$dir/child" ] && kill -INT "$(cat "$dir/child")" 2>/dev/null
  flock -w 30 "$dir/lock" true
  state
}

status() {
  if locked; then state; fi
  exit 0
}

wait_end() {
  [ -e "$dir/lock" ] && flock -s "$dir/lock" true
  state
}

case "${1:-}" in
pick) pick ;;
focused) focused ;;
start) start "$2" "$3" "$4" "${5:-yes}" "${6:-}" ;;
stop) stop ;;
status) status ;;
wait) wait_end ;;
run)
  shift
  run "$@"
  ;;
*)
  echo "usage: record.sh pick|focused|start|stop|status|wait" >&2
  exit 2
  ;;
esac
