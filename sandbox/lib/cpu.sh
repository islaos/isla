# isla-sandbox slow CPU mode: runs the sandbox's Quickshell in a transient
# user scope whose CPU quota approximates a CPU clocked at about 1 GHz.
# sandbox and prog are globals of isla-sandbox.sh and common.sh; user_rt
# and user_bus come from host.sh.
# shellcheck shell=bash disable=SC2154

# "CPUS QUOTA" on stdout: the CPUs Quickshell is pinned to
# (ISLA_SANDBOX_SLOW_CPUS, default two P-cores here) and the quota, in
# percent of one CPU, that gives each of them ISLA_SANDBOX_SLOW_MHZ
# (default 1000) of its top clock.
slow_cpu_plan() {
  local cpus=${ISLA_SANDBOX_SLOW_CPUS:-2,4} mhz=${ISLA_SANDBOX_SLOW_MHZ:-1000} c khz max=0 n=0 list
  [[ $mhz =~ ^[0-9]+$ ]] || die "ISLA_SANDBOX_SLOW_MHZ=$mhz is not a number"
  IFS=, read -ra list <<<"$cpus"
  for c in "${list[@]}"; do
    [[ $c =~ ^[0-9]+$ ]] || die "ISLA_SANDBOX_SLOW_CPUS=$cpus is not a comma separated list of CPU numbers"
    khz=$(cat "/sys/devices/system/cpu/cpu$c/cpufreq/cpuinfo_max_freq" 2>/dev/null) ||
      die "cpu$c has no cpufreq (absent or offline); set ISLA_SANDBOX_SLOW_CPUS to CPUs of this machine, e.g. 0,1"
    [ "$khz" -gt "$max" ] && max=$khz
    n=$((n + 1))
  done
  [ "$n" -gt 0 ] || die "ISLA_SANDBOX_SLOW_CPUS is empty"
  echo "$cpus $((n * mhz * 100000 / max))"
}

# Like in_sandbox, under the cap: systemd-run talks to the real user
# manager (the sandbox env points at the sandbox's own bus), then the
# command runs with exactly the sandbox environment, pinned by taskset.
# A 1 ms quota period keeps the throttling finer than a 240 Hz frame.
slow_cpu_run() {
  local cpus quota vars cmd
  read -r cpus quota <"$sandbox/slow-cpu"
  mapfile -d '' vars <"$sandbox/env"
  cmd=$(resolve "$1")
  shift
  env -i XDG_RUNTIME_DIR="$user_rt" DBUS_SESSION_BUS_ADDRESS="$user_bus" \
    "$(resolve systemd-run)" --user --scope --quiet --collect \
    --description="isla-sandbox slow CPU ($sandbox)" \
    -p CPUQuota="$quota%" -p CPUQuotaPeriodSec=1ms -- \
    "$(resolve env)" -i "${vars[@]}" "$(resolve taskset)" -c "$cpus" "$cmd" "$@"
}
