#!/usr/bin/env bash
# Prints the argv prefix Isla runs the player under (bubblewrap, optionally in a systemd scope), for the headless client's --wrap.
#
# bwrap-player.sh [--scope] [--play MINOR] [--mpv-log]
# --play MINOR: Play mode's devices (the render node; on NVIDIA its nodes,
# on Mesa the node's sysfs entries) and /run/opengl-driver; Preview and
# Still get none of them.
# --scope: inside systemd-run --user --scope with Isla's limits.
# --mpv-log: ISLA_PLAYER_MPV_LOG=1 inside (mpv's verbose log on stderr).
# NVIDIA_NODES (environment): the /dev/nvidia* names to bind, by default
# Isla's: nvidia0 nvidiactl nvidia-uvm (no nvidia-modeset or
# nvidia-uvm-tools: NVDEC and NVIDIA's EGL work without them).
# The words are space separated; no path in them has a space (store paths).
set -euo pipefail

scope=0 minor="" mpvlog=0
while [ $# -gt 0 ]; do
  case $1 in
  --scope) scope=1 ;;
  --play) minor=${2:?--play needs the render node minor} && shift ;;
  --mpv-log) mpvlog=1 ;;
  *) echo "usage: bwrap-player.sh [--scope] [--play MINOR] [--mpv-log]" >&2 && exit 2 ;;
  esac
  shift
done

args=()
if [ "$scope" = 1 ]; then
  args+=(systemd-run --user --scope --quiet --collect -p MemoryMax=1G -p MemorySwapMax=0 -p CPUQuota=200%
    -p TasksMax=64 --)
fi
bwrap=$(command -v bwrap) || { echo "bwrap-player: no bwrap in PATH" >&2 && exit 1; }
args+=("$bwrap" --unshare-all --die-with-parent --new-session --cap-drop ALL --clearenv
  --ro-bind /nix/store /nix/store --dev /dev --proc /proc --tmpfs /tmp)
if [ "$mpvlog" = 1 ]; then
  args+=(--setenv ISLA_PLAYER_MPV_LOG 1)
fi
if [ -n "$minor" ]; then
  args+=(--setenv LD_LIBRARY_PATH /run/opengl-driver/lib --ro-bind-try /run/opengl-driver /run/opengl-driver
    --dev-bind "/dev/dri/renderD$minor" "/dev/dri/renderD$minor")
  if [ "$(cat "/sys/class/drm/renderD$minor/device/vendor" 2>/dev/null)" = 0x10de ]; then
    # NVIDIA: its device nodes (CUDA needs nvidia-uvm); no /sys.
    for name in ${NVIDIA_NODES:-nvidia0 nvidiactl nvidia-uvm}; do
      if [ -e "/dev/$name" ]; then
        args+=(--dev-bind "/dev/$name" "/dev/$name")
      fi
    done
  else
    # Mesa finds its EGL device through libdrm, which reads the node's
    # /sys/dev/char entry and its PCI device directory.
    pci=$(readlink -f "/sys/dev/char/226:$minor/device")
    args+=(--ro-bind /sys/dev/char /sys/dev/char --ro-bind "$pci" "$pci")
  fi
fi
echo "${args[*]} --"
