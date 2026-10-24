#!/usr/bin/env bash
# The lock screen in isla-sandbox: the sandbox's isla-lock (this checkout's shell/lock.qml under modules/lock/isla-lock-session.sh), its fake PAM stacks, the backdrop baker, hypridle with test timeouts, and the lock's dev IPC.
#
# Runs with the sandbox's environment (`isla-sandbox run`, or as the
# island's ISLA_LOCKER and ISLA_LOCK_BAKE: start the sandbox with
# `ISLA_LOCKER=$PWD/tools/lock/sandbox-lock.sh "ISLA_LOCK_BAKE=$PWD/tools/lock/sandbox-lock.sh bake" ISLA_DEV=1`):
#   sandbox-lock.sh [lock]          isla-lock, as hypridle and the island run it
#                                   (ISLA_LOCK_CONFIG_TEST: another entrypoint
#                                   than shell/lock.qml, for the watchdog)
#   sandbox-lock.sh ipc FN [ARG...] the lock's dev IPC (isladevlock: state,
#                                   media, leave, come, framesStart, framesStop)
#   sandbox-lock.sh pam MODE        the fake PAM: ok (`isla-test` unlocks,
#                                   anything else is wrong), twice (then a
#                                   second prompt wants `4242`), locked (it
#                                   refuses before asking, as faillock does
#                                   in a lockout), error (PAM itself fails)
#   sandbox-lock.sh pam delay S     PAM takes S seconds to answer
#   sandbox-lock.sh bake SCREEN PATH W H   the backdrop baker (isla-lock-bake)
#   sandbox-lock.sh idle LOCK OFF   hypridle (isla-idle) with Lock after LOCK s
#                                   and Turn off monitors after OFF s (0: never)
# The sandbox has no user manager, so where the module starts
# isla-lock.service this starts the supervisor itself, detached in its own
# session, after the same shared flock check isla-lock makes. It runs in
# its caller's cgroup: in a --slow-cpu sandbox, lock through the island
# (`isla-sandbox qs ipc call isladevpower lock`), whose children share
# its capped scope.
# The PAM config the lock reads lives in $ISLA_SANDBOX_OWNED/pam, never
# /etc/pam.d: pam_exec runs this script (`pam-check`), which compares the
# password with `isla-test`. The real password and pam_unix are never used.
set -euo pipefail

# pam_exec's program: the password on stdin, NUL ended; exit 0 accepts it.
# Bash builtins only until the delay: pam_exec runs it with no PATH.
pam_check() {
  local dir=$1 want=$2 password="" delay=0
  IFS= read -r -d '' password || true
  [ -r "$dir/delay" ] && delay=$(<"$dir/delay")
  [ "$delay" = 0 ] || "$(<"$dir/sleep")" "$delay"
  [ "$password" = "$want" ]
}
if [ "${1:-}" = pam-check ]; then
  pam_check "${2:?}" "${3:-isla-test}"
  exit
fi

here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
root=$(dirname "$(dirname "$here")")
sandbox=${ISLA_SANDBOX_OWNED:?run inside an isla-sandbox: isla-sandbox run, or as the island ISLA_LOCKER}
pam=$sandbox/pam

# The PAM stacks. A pam_exec check, then pam_deny, so a wrong password is
# PAM_AUTH_ERR (pam_exec alone says PAM_SYSTEM_ERR). `twice` asks again
# through pam_stress ("STRESS Password: "), whose answer the second check
# wants to be 4242; `locked` says so (pam_echo) and denies before any
# prompt; `error` names a module that does not exist. pam_exec clears
# PATH, so every path is absolute.
write_pam() {
  local check
  check="pam_exec.so quiet expose_authtok $(command -v bash) $here/sandbox-lock.sh pam-check $pam"
  mkdir -p "$pam"
  case ${1:-ok} in
  error) echo "auth required pam_isla_sandbox_missing.so" ;;
  locked)
    echo "auth optional pam_echo.so The account is locked for 10 minutes."
    echo "auth requisite pam_deny.so"
    ;;
  twice)
    echo "auth requisite $check isla-test"
    echo "auth requisite pam_stress.so"
    echo "auth [success=done default=ignore] $check 4242"
    echo "auth requisite pam_deny.so"
    ;;
  *)
    echo "auth [success=done default=ignore] $check isla-test"
    echo "auth requisite pam_deny.so"
    ;;
  esac >"$pam/isla-lock"
  command -v sleep >"$pam/sleep"
}

# The lock's own tools beyond the sandbox's PATH: gdbus (its resume watch)
# and magick (the baker), built once per sandbox.
lock_path() {
  if [ ! -f "$sandbox/lock-path" ]; then
    nix build --no-link --print-out-paths --inputs-from "$root" nixpkgs#glib.bin nixpkgs#imagemagick |
      sed 's|$|/bin|' | paste -sd: >"$sandbox/lock-path"
  fi
  cat "$sandbox/lock-path"
}

case ${1:-lock} in
lock)
  [ -f "$pam/isla-lock" ] || write_pam ok
  exec 9>"$XDG_RUNTIME_DIR/isla-lock.lock"
  flock -s -w 3 9 || exit 0
  exec 9>&-
  export ISLA_LOCK_QS ISLA_LOCK_CONFIG=${ISLA_LOCK_CONFIG_TEST:-$root/shell/lock.qml} ISLA_LOCK_PAM_DIR=$pam \
    "ISLA_LOCK_BAKE=$here/sandbox-lock.sh bake" QS_DISABLE_CRASH_HANDLER=1 PATH
  ISLA_LOCK_QS=$(cat "$sandbox/quickshell")
  PATH=$(lock_path):$PATH
  setsid bash "$root/modules/lock/isla-lock-session.sh" >>"$sandbox/isla-lock.log" 2>&1 </dev/null &
  ;;
ipc)
  shift
  exec "$(cat "$sandbox/quickshell")" -p "$root/shell/lock.qml" ipc call isladevlock "$@"
  ;;
pam)
  case ${2:-} in
  ok | error | twice | locked) write_pam "$2" ;;
  delay) echo "${3:?seconds}" >"$pam/delay" ;;
  *)
    echo "usage: sandbox-lock.sh pam ok|twice|locked|error|delay S" >&2
    exit 2
    ;;
  esac
  ;;
bake)
  shift
  PATH=$(lock_path):$PATH exec bash "$root/modules/lock/lock-bake.sh" "$@"
  ;;
idle)
  mkdir -p "$XDG_STATE_HOME/isla"
  printf '{"lockAfter": %d, "monitorsOffAfter": %d}\n' "${2:?lock after s}" "${3:?monitors off after s}" >"$XDG_STATE_HOME/isla/idle.json"
  hypridle=$(nix build --no-link --print-out-paths --inputs-from "$root" nixpkgs#hypridle)/bin
  jq=$(nix build --no-link --print-out-paths --inputs-from "$root" nixpkgs#jq.bin)/bin
  PATH=$hypridle:$jq:$PATH ISLA_LOCKER=$here/sandbox-lock.sh setsid bash "$root/modules/lock/isla-idle.sh" \
    >>"$sandbox/hypridle.log" 2>&1 </dev/null &
  echo "hypridle: $sandbox/hypridle.log"
  ;;
*)
  sed -n '6,21p' "${BASH_SOURCE[0]}" >&2
  exit 2
  ;;
esac
