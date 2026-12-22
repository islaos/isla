#!/usr/bin/env bash
# isla-sandbox: run an Isla config in its own headless Hyprland, so it can be
# tested (screenshots, pointer, IPC, notifications) without touching the live
# session. This entrypoint picks the sandbox and dispatches the command; the
# parts live in lib/ next to it. See `isla-sandbox help`.
# shellcheck source-path=SCRIPTDIR
set -euo pipefail

lib_dir=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib
# shellcheck source=lib/common.sh
source "$lib_dir/common.sh"
# shellcheck source=lib/usage.sh
source "$lib_dir/usage.sh"
# shellcheck source=lib/host.sh
source "$lib_dir/host.sh"
# shellcheck source=lib/copy.sh
source "$lib_dir/copy.sh"
# shellcheck source=lib/compositor.sh
source "$lib_dir/compositor.sh"
# shellcheck source=lib/start/session-bus.sh
source "$lib_dir/start/session-bus.sh"
# shellcheck source=lib/input.sh
source "$lib_dir/input.sh"
# shellcheck source=lib/start/start-args.sh
source "$lib_dir/start/start-args.sh"
# shellcheck source=lib/start.sh
source "$lib_dir/start.sh"
# shellcheck source=lib/start/env.sh
source "$lib_dir/start/env.sh"
# shellcheck source=lib/stop.sh
source "$lib_dir/stop.sh"
# shellcheck source=lib/shot.sh
source "$lib_dir/shot.sh"
# shellcheck source=lib/cpu.sh
source "$lib_dir/cpu.sh"
# shellcheck source=fakes/system.sh
source "$lib_dir/../fakes/system.sh"
# shellcheck source=fakes/cmd/fake-cmd.sh
source "$lib_dir/../fakes/cmd/fake-cmd.sh"
# shellcheck source=fakes/audio.sh
source "$lib_dir/../fakes/audio.sh"
# shellcheck source=namespace/holder.sh
source "$lib_dir/../namespace/holder.sh"
# shellcheck source=namespace/mounts.sh
source "$lib_dir/../namespace/mounts.sh"
# shellcheck source=fakes/inuse.sh
source "$lib_dir/../fakes/inuse.sh"

sandbox=${ISLA_SANDBOX:-}
if [ "${1:-}" = -s ]; then
  [ $# -ge 2 ] || die "-s needs a directory"
  sandbox=$2
  shift 2
fi

cmd=${1:-help}
[ $# -gt 0 ] && shift
case $cmd in
start) cmd_start "$@" ;;
stop) cmd_stop ;;
list) cmd_list ;;
env) need_sandbox && print_env ;;
run) need_sandbox && in_sandbox "$@" ;;
qs) need_sandbox && sb_quickshell "$@" ;;
restart) cmd_restart ;;
hyprctl) need_sandbox && in_sandbox hyprctl "$@" ;;
notify) need_sandbox && in_sandbox notify-send "$@" ;;
shot) cmd_shot "$@" ;;
move) need_sandbox && cmd_move "$@" ;;
drag) need_sandbox && cmd_drag "$@" ;;
click) need_sandbox && input_cmd click "${1:-left}" ;;
press) need_sandbox && input_cmd button "${1:-left}" press ;;
release) need_sandbox && input_cmd button "${1:-left}" release ;;
scroll) need_sandbox && input_cmd scroll "${1:?usage: $prog scroll DY}" ;;
key) need_sandbox && input_cmd key "${1:?usage: $prog key COMBO}" ;;
keydown) need_sandbox && input_cmd keydown "${1:?usage: $prog keydown KEY}" ;;
keyup) need_sandbox && input_cmd keyup "${1:?usage: $prog keyup KEY}" ;;
type) need_sandbox && input_cmd type "${1:?usage: $prog type TEXT}" ;;
hold) need_sandbox && input_cmd hold "${1:-none}" ;;
log) need_sandbox && echo "$sandbox/quickshell.log" ;;
fake) cmd_fake "$@" ;;
help | -h | --help) usage ;;
*)
  usage >&2
  exit 2
  ;;
esac
