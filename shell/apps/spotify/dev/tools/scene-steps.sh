# The step runner of the Spotify scene tools: one step, a scene's steps, start and end.
# Sourced by lib.sh; its globals are read by the scripts that source lib.sh.
# shellcheck shell=bash disable=SC2034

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
