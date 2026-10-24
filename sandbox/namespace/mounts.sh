# isla-sandbox namespace mounts: run once inside the namespace, with its capabilities, a private /run and /dev holding only what the sandbox needs.
# holder.sh runs them through `declare -f`, before anything else enters.
# shellcheck shell=bash

# $1 the sandbox dir, $2 the user's uid. Each tree is built in a staging
# dir under $1/ns, since its binds come from the real one, then moved over
# it. Directories rather than sockets everywhere: a restart of a real
# service replaces its socket, which would take a bind on the old one
# with it, and a directory also covers sockets made later.
ns_mounts() {
  local dir=$1
  ns_private_run "$dir" "$2"
  ns_private_dev "$dir/ns/dev"
  # The live Xwayland's sockets; the sandbox runs no Xwayland.
  if [ -d /tmp/.X11-unix ]; then
    mount --bind "$dir/ns/x11" /tmp/.X11-unix
  fi
  # The user manager delegates its cgroups to the user: cgroup.kill and
  # cgroup.freeze there would stop the live session's apps. The user's
  # FUSE connections' abort files would kill the live document portal
  # and gvfs.
  mount -t tmpfs -o ro,mode=755,nosuid,nodev,noexec tmpfs /sys/fs/cgroup
  if [ -d /sys/fs/fuse/connections ]; then
    mount -t tmpfs -o ro,mode=755,nosuid,nodev,noexec tmpfs /sys/fs/fuse/connections
  fi
  mount --move "$dir/ns/run" /run
  mount --move "$dir/ns/dev" /dev
}

# A read only /run with only: the system's symlinks (PATH, the GL
# drivers), udev's database and the resolver's files read only (device
# enumeration, DNS through /etc/resolv.conf), the sandbox's system bus
# directory as /run/dbus and its runtime dir as /run/user/$2. No daemon's
# socket (NordVPN, Docker, CUPS, sshd, polkit's agent helper, systemd's
# varlink, tailscale) and no setuid wrappers.
ns_private_run() {
  local run=$1/ns/run f
  mount -t tmpfs -o mode=755,nosuid,nodev tmpfs "$run"
  for f in current-system booted-system opengl-driver opengl-driver-32; do
    if [ -L "/run/$f" ]; then
      ln -s "$(readlink "/run/$f")" "$run/$f"
    fi
  done
  mkdir -p "$run/dbus" "$run/user/$2"
  mount --bind "$1/ns/dbus" "$run/dbus"
  mount --bind "$1/r" "$run/user/$2"
  for f in udev systemd/resolve; do
    if [ -d "/run/$f" ]; then
      mkdir -p "$run/$f"
      mount --bind -o ro "/run/$f" "$run/$f"
    fi
  done
  mount -o remount,bind,ro "$run"
}

# A read only /dev with only: the GPUs (dri), the plain character devices,
# the controlling terminal, a pty instance and a /dev/shm of its own, and
# the fd links. No i2c (the monitors), input, uinput, rfkill, snd, hidraw,
# video or fb.
ns_private_dev() {
  local dev=$1 f
  mount -t tmpfs -o mode=755,nosuid tmpfs "$dev"
  for f in null zero full random urandom tty; do
    touch "$dev/$f"
    mount --bind "/dev/$f" "$dev/$f"
  done
  mkdir "$dev/dri" "$dev/pts" "$dev/shm"
  mount --bind /dev/dri "$dev/dri"
  mount -t devpts -o newinstance,ptmxmode=0666,mode=0620 devpts "$dev/pts"
  mount -t tmpfs -o mode=1777,nosuid,nodev tmpfs "$dev/shm"
  ln -s pts/ptmx "$dev/ptmx"
  ln -s /proc/self/fd "$dev/fd"
  ln -s /proc/self/fd/0 "$dev/stdin"
  ln -s /proc/self/fd/1 "$dev/stdout"
  ln -s /proc/self/fd/2 "$dev/stderr"
  mount -o remount,bind,ro "$dev"
}
