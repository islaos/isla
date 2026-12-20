# The scene tables of the Spotify scene tools: loading, picking and the clock pinning.
# Sourced by lib.sh; its globals are read by the scripts that source lib.sh.
# shellcheck shell=bash disable=SC2034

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
