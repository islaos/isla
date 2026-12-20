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
here=$(dirname "$self")

# shellcheck source=record-state.sh disable=SC1091
. "$here/record-state.sh"
# shellcheck source=record-pick.sh disable=SC1091
. "$here/record-pick.sh"
# shellcheck source=record-run.sh disable=SC1091
. "$here/record-run.sh"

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
