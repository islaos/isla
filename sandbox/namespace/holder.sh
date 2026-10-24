# isla-sandbox namespace: the user, mount, pid and IPC namespace everything the sandbox runs lives in, its holder, and the prefix that enters it.
# sandbox and prog are globals of isla-sandbox.sh and common.sh; ns_mounts
# and its parts come from mounts.sh.
# shellcheck shell=bash disable=SC2154

# The holder is the namespace's init, tini, which reaps the orphans of
# everything entered later; unshare stays outside as its parent and kills
# it if it goes. Only the user's uid is mapped (docs/sandbox.md, "The
# namespace"). The namespace file, which ns_prefix needs to enter, is
# written last: nothing runs in the namespace before its mounts.
start_namespace() {
  local vars parent pid="" ns=""
  mapfile -d '' vars <"$sandbox/env"
  env -i "${vars[@]}" "$(resolve setsid)" "$(resolve unshare)" --user --map-current-user \
    --mount --pid --ipc --fork --mount-proc --kill-child \
    "$(resolve tini)" -- "$(resolve sleep)" infinity </dev/null >/dev/null 2>&1 &
  parent=$!
  for _ in $(seq 50); do
    [ -d "/proc/$parent" ] || die "the namespace holder exited"
    pid=$(cut -d' ' -f1 "/proc/$parent/task/$parent/children" 2>/dev/null) || pid=""
    # tini runs once unshare has mounted the namespace's /proc.
    if [ -n "$pid" ] && [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = tini ]; then
      ns=$(readlink "/proc/$pid/ns/user") && [ "$ns" != "$(readlink /proc/$$/ns/user)" ] && break
    fi
    ns=""
    sleep 0.1
  done
  [ -n "$ns" ] || die "the namespace did not come up"
  prepare_mounts
  "$(resolve nsenter)" --target "$pid" --user --mount --preserve-credentials --keep-caps \
    "$(resolve bash)" -c "set -euo pipefail; $(declare -f ns_mounts ns_private_run ns_private_dev); ns_mounts \"\$@\"" \
    _ "$sandbox" "$(id -u)" || die "could not set up the namespace's /run and /dev"
  echo "$pid $(proc_start "$pid") $ns" >"$sandbox/namespace"
}

# What the mounts bind in: the dirs they are built in, the system bus
# directory (its socket leads to the fakes' bus or, without them, to a
# dead socket) and an empty dir for /tmp/.X11-unix.
prepare_mounts() {
  local sys=$sandbox/r/system_bus_socket
  if [ "$start_with_fakes" = 0 ]; then
    sys=$sandbox/r/no_system_bus
    python3 -c 'import socket, sys; socket.socket(socket.AF_UNIX).bind(sys.argv[1])' "$sys"
  fi
  mkdir -p "$sandbox/ns/run" "$sandbox/ns/dev" "$sandbox/ns/dbus" "$sandbox/ns/x11"
  ln -s "$sys" "$sandbox/ns/dbus/system_bus_socket"
}

# The start time of process $1, in clock ticks since boot: with the pid,
# it names one process for good.
proc_start() {
  local stat fields
  stat=$(cat "/proc/$1/stat" 2>/dev/null) || return 0
  read -ra fields <<<"${stat##*) }"
  echo "${fields[19]}"
}

# Sets ns_enter, the command prefix that runs a command in the sandbox's
# namespace: as the user, with no capabilities and no_new_privs (so no
# setuid bit or file capability raises anything), in the current
# directory, with exactly the sandbox environment plus $@ (NAME=VALUE).
# The holder must still be the one start recorded (pid, start time and
# namespace), and the command checks from inside that it is in that
# namespace before it runs.
ns_prefix() {
  local pid start ns vars check
  read -r pid start ns 2>/dev/null <"$sandbox/namespace" ||
    die "$sandbox has no namespace (it is starting, or an older isla-sandbox started it)"
  [ "$(readlink "/proc/$pid/ns/user" 2>/dev/null)" = "$ns" ] && [ "$(proc_start "$pid")" = "$start" ] ||
    die "$sandbox's namespace is gone; stop it and start it again"
  mapfile -d '' vars <"$sandbox/env"
  check="[ \"\$($(resolve readlink) /proc/self/ns/user)\" = \"\$0\" ] || "
  check+="{ echo '$prog: not in the sandbox namespace' >&2; exit 125; }; exec \"\$@\""
  # shellcheck disable=SC2034 # the callers run it
  ns_enter=("$(resolve nsenter)" --target "$pid" --user --mount --pid --ipc --preserve-credentials --wd="$PWD"
    "$(resolve setpriv)" --no-new-privs "$(resolve env)" -i "${vars[@]}" "$@" "$(resolve bash)" -c "$check" "$ns")
}
