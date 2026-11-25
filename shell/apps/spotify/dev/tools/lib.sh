# Shared by the Spotify scene tools: paths, the scene tables (scenes/*.steps) and the step runner.
# Its globals are read by the scripts that source it.
# shellcheck shell=bash disable=SC2034

TOOLS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
MOCK_DIR=${SPOTIFY_MOCK_DIR:-~/isla-mocks/spotify-final}
OUT_DIR=${SPOTIFY_COMPARE_DIR:-/tmp/spotify-compare}
SETTLE_MS=${SETTLE_MS:-1200}
SANDBOX_CMD=${ISLA_SANDBOX_CMD:-isla-sandbox}
# The scene tables in manifest order (SPEC.md section 10).
SCENE_FILES=(now-playing lyrics browse queue-devices setup-states island keyboard components)
# IPC functions of the `spotifydev` target that a step passes through as is.
IPC_VERBS=" reset poll scenario auth latency reduced lyricStrip lyrics open openOn close present browse search page devices select notice next previous playPause "
# The mock's static frames stop its clock; the default position when a scene sets none.
DEFAULT_PROGRESS_MS=65900
# Where `park` leaves the pointer: on the desktop, away from the island, per monitor.
declare -A PARK=([DP-2]="200 1300" [DP-4]="2760 1000")

die() {
  echo "error: $*" >&2
  exit 1
}

now_ms() { date +%s%3N; }

sleep_ms() { sleep "$(printf '%d.%03d' $(($1 / 1000)) $(($1 % 1000)))"; }

need_sandbox() {
  [[ -n ${ISLA_SANDBOX:-} ]] || die "ISLA_SANDBOX is not set; run the export lines from isla-sandbox start"
  [[ -d $ISLA_SANDBOX ]] || die "no sandbox at $ISLA_SANDBOX"
}

sbx() { "$SANDBOX_CMD" -s "$ISLA_SANDBOX" "$@"; }

ipc() { sbx qs ipc call spotifydev "$@" >/dev/null; }

# Reads every table into SCENE_IDS (ordered), SCENE_MON, SCENE_DEFER, SCENE_CLOCK and
# SCENE_STEPS (one step per line). A table line is `scene <id> [monitor]`, `deferred <reason>`,
# `clock <ms|off>` or a step.
load_scenes() {
  local file line verb rest id="" mon
  SCENE_IDS=()
  declare -gA SCENE_MON=() SCENE_DEFER=() SCENE_CLOCK=() SCENE_STEPS=()
  for file in "${SCENE_FILES[@]}"; do
    while IFS= read -r line || [[ -n $line ]]; do
      read -r verb rest <<<"$line"
      [[ -z $verb || $verb == \#* ]] && continue
      case $verb in
      scene)
        read -r id mon <<<"$rest"
        SCENE_IDS+=("$id")
        SCENE_MON[$id]=${mon:-DP-2}
        SCENE_STEPS[$id]=""
        ;;
      deferred) SCENE_DEFER[$id]=$rest ;;
      clock) SCENE_CLOCK[$id]=$rest ;;
      *) SCENE_STEPS[$id]+="$verb $rest"$'\n' ;;
      esac
    done <"$TOOLS_DIR/scenes/$file.steps"
  done
}

# The ids named on the command line (validated), or every scene.
pick_ids() {
  local id
  if (($# == 0)); then
    printf '%s\n' "${SCENE_IDS[@]}"
    return
  fi
  for id in "$@"; do
    [[ -n ${SCENE_MON[$id]:-} ]] || die "unknown scene $id"
    echo "$id"
  done
}

# One step: an IPC call, or pointer and keyboard input in the sandbox.
run_step() {
  local verb rest px py args=()
  read -r verb rest <<<"$1"
  if [[ $verb == set ]]; then
    ipc set "$rest"
    return
  fi
  eval "args=($rest)"
  # Opens on the scene's monitor by name: after a DP-4 scene, Quickshell's idea of the focused
  # monitor can lag behind Hyprland's in the sandbox.
  if [[ $verb == open ]]; then
    ipc openOn "$SCENE_MONITOR"
    return
  fi
  if [[ $IPC_VERBS == *" $verb "* ]]; then
    ipc "$verb" "${args[@]}"
    return
  fi
  case $verb in
  vkey) ipc key "${args[@]}" ;;
  vscroll) ipc scroll "${args[@]}" ;;
  wait) sleep_ms "${args[0]}" ;;
  move) sbx move "${args[@]}" ;;
  park)
    read -r px py <<<"${PARK[$SCENE_MONITOR]}"
    sbx move "$px" "$py"
    ;;
  click) sbx click "${args[@]}" ;;
  press) sbx press "${args[@]}" && PRESSED=${args[0]:-left} ;;
  release) sbx release "${args[@]}" && PRESSED="" ;;
  scroll) sbx scroll "${args[@]}" ;;
  key) sbx key "${args[@]}" ;;
  type) sbx type "${args[@]}" ;;
  hold) sbx hold "${args[@]}" && HELD=${args[0]:-} ;;
  focus) sbx hyprctl dispatch "hl.dsp.focus({ monitor = \"${args[0]}\" })" >/dev/null ;;
  *)
    echo "unknown step: $1" >&2
    return 1
    ;;
  esac
}

# The scene's steps, one per line.
scene_steps() { printf '%s' "${SCENE_STEPS[$1]}"; }

# The position the mock's static frame shows for scene $1: its `clock`, else the last
# progressMs its steps set, else the default; `off` when the steps seek by themselves.
scene_clock() {
  local ms
  [[ -n ${SCENE_CLOCK[$1]:-} ]] && {
    echo "${SCENE_CLOCK[$1]}"
    return
  }
  ms=$(scene_steps "$1" | grep -o '"progressMs": *[0-9]*' | tail -n 1 | grep -o '[0-9]*$' || true)
  echo "${ms:-$DEFAULT_PROGRESS_MS}"
}

# The mock backend's clock runs: sets scene $1's position again right before its shot, early by
# the wait after it plus the shot's own start (about 50 ms), so the shot lands on it.
pin_clock() {
  # 1200: a re-pinned clock can move the lyrics follow spring (0.5 s response), let it land
  local ms pin=${PIN_MS:-1200}
  ms=$(scene_clock "$1")
  [[ $ms == off ]] && return
  ms=$((ms - pin - 50))
  run_step "set {\"progressMs\": $((ms < 0 ? 0 : ms))}" && sleep_ms "$pin"
}

# Index (from 0) of the trigger: the last step that is not `park` or `wait`.
trigger_index() {
  local i=0 at=-1 verb rest
  while read -r verb rest; do
    [[ $verb != park && $verb != wait ]] && at=$i
    i=$((i + 1))
  done < <(scene_steps "$1")
  echo "$at"
}

# Runs steps [from, to) of scene $1 (steps read on fd 3, so no command eats them).
run_steps() {
  local id=$1 from=${2:-0} to=${3:-1000000} i=0 step
  SCENE_MONITOR=${SCENE_MON[$id]}
  while IFS= read -r -u 3 step; do
    if ((i >= from && i < to)); then
      run_step "$step" </dev/null || {
        echo "step failed in $id: $step" >&2
        return 1
      }
    fi
    i=$((i + 1))
  done 3< <(scene_steps "$id")
}

# A clean start for scene $1: Spotify closed, the mock store reset, the scene's monitor focused
# (a DP-4 scene must not leave the next one opening there), the pointer parked.
start_scene() {
  PRESSED="" HELD=""
  SCENE_MONITOR=${SCENE_MON[$1]}
  run_step close && run_step poll false && run_step reset && run_step focus "$SCENE_MONITOR" && run_step park &&
    sleep_ms "${CLOSE_MS:-450}"
}

# Lets go of a button or modifiers a scene left down.
end_scene() {
  if [[ -n ${PRESSED:-} ]]; then sbx release "$PRESSED" || true; fi
  if [[ -n ${HELD:-} ]]; then sbx hold none || true; fi
  PRESSED="" HELD=""
}

# Escapes text for HTML.
html_esc() {
  local s=${1//&/&amp;}
  s=${s//</&lt;}
  printf '%s' "${s//>/&gt;}"
}
