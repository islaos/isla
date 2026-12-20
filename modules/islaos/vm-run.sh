# islaos-vm: start, drive and photograph the islaOS VM. State lives in $ISLAOS_VM_DIR (default /tmp/islaos-vm).
# shellcheck shell=bash
# ISLAOS_VM_BIN is the VM's run script, set by the wrapper in vm-app.nix.
dir=${ISLAOS_VM_DIR:-/tmp/islaos-vm}
mkdir -p "$dir"
ssh_opts=(-p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR)

monitor() { printf '%s\n' "$1" | socat -t 1 - "UNIX-CONNECT:$dir/monitor" >/dev/null; }
guest() { SSHPASS=isla sshpass -e ssh "${ssh_opts[@]}" isla@127.0.0.1 "$@"; }
# The user's runtime dir and Hyprland, for Quickshell's IPC and grim.
session() {
  guest "export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1; export HYPRLAND_INSTANCE_SIGNATURE=\$(ls \$XDG_RUNTIME_DIR/hypr | head -1); $*"
}

start() {
  # virgl through egl-headless, or a gtk window; ISLAOS_VM_GL=0 is software.
  local mode=$1 display="egl-headless" gpu="virtio-vga-gl,xres=1920,yres=1080"
  [ "$mode" = window ] && display="gtk,gl=on"
  if [ "${ISLAOS_VM_GL:-1}" = 0 ]; then
    gpu="virtio-vga,xres=1920,yres=1080"
    display=none
    [ "$mode" = window ] && display="gtk"
  fi
  export NIX_DISK_IMAGE="$dir/disk.qcow2"
  export QEMU_OPTS="-vga none -device $gpu -display $display -monitor unix:$dir/monitor,server,nowait -pidfile $dir/pid ${QEMU_OPTS:-}"
  if [ "$mode" = window ]; then
    exec "$ISLAOS_VM_BIN"
  fi
  nohup "$ISLAOS_VM_BIN" >"$dir/qemu.log" 2>&1 &
  echo "started, log in $dir/qemu.log"
}

wait_ready() {
  local i
  for ((i = 0; i < ${1:-150}; i++)); do
    if session 'qs -c isla ipc show >/dev/null 2>&1' 2>/dev/null; then
      echo "Isla answers IPC after $i polls"
      return 0
    fi
    sleep 2
  done
  echo "Isla did not come up" >&2
  return 1
}

# grim inside the guest works with virgl, where QEMU has no surface to dump.
shot() {
  local out=${1:?usage: islaos-vm shot FILE.png}
  if [ "${ISLAOS_VM_GL:-1}" = 0 ]; then
    monitor "screendump $dir/shot.ppm"
    sleep 1
    magick "$dir/shot.ppm" "$out"
  else
    session 'grim -' >"$out"
  fi
  echo "$out"
}

case "${1:-run}" in
  run) start window ;;
  headless) start headless ;;
  wait) wait_ready "${2:-}" ;;
  shot) shot "${2:-}" ;;
  ssh) shift; guest "$@" ;;
  ipc) shift; session "qs -c isla ipc call $*" ;;
  key) monitor "sendkey ${2:?usage: islaos-vm key super-i}" ;;
  stop)
    monitor quit || true
    rm -f "$dir/pid"
    ;;
  *)
    echo "usage: islaos-vm run|headless|wait [polls]|shot FILE|ssh CMD|ipc ARGS|key KEYS|stop" >&2
    exit 2
    ;;
esac
