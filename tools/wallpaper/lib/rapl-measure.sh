# Isla wallpaper decode measurement: the root energy reads, the game guard and the samplers; sourced by rapl-decode.sh.
# rapl, window, gpuphase and range are its globals.
# shellcheck shell=bash disable=SC2154,SC2034

# The root reads: an absolute cat of two fixed files, nothing from PATH.
energy=/sys/class/powercap/intel-rapl:0
root_cat=(sudo /run/current-system/sw/bin/cat)
read_root() { "${root_cat[@]}" "$energy/$1"; }
# Asked for only after the builds and the clips, right before the first
# read, so sudo's cached credentials cannot lapse mid-measurement (every
# read refreshes them).
ask_sudo() {
  if [ "$rapl" = print ]; then
    echo "rapl-decode: would run: sudo -v, then ${root_cat[*]} $energy/energy_uj (and $energy/max_energy_range_uj)"
  elif [ "$rapl" = 1 ]; then
    echo "rapl-decode: sudo for $energy/energy_uj only"
    sudo -v
    range=$(read_root max_energy_range_uj)
  fi
}

guard() {
  local busy=""
  pgrep -x cs2 >/dev/null && busy+=" cs2"
  pgrep -f -i 'steam_app|gamescope|proton' >/dev/null && busy+=" steam/gamescope/proton"
  if command -v gamemoded >/dev/null; then
    case $(DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus" gamemoded -s 2>&1) in
    *"is active"*) busy+=" gamemode" ;;
    esac
  fi
  if [ -n "$busy" ]; then
    echo "rapl-decode: a game is running ($busy ), not measuring" >&2
    exit 1
  fi
}

energy_uj() { if [ "$rapl" = 1 ]; then read_root energy_uj; else echo 0; fi; }
# Package watts from two energy_uj readings over the window, across a wrap.
watts() {
  [ "$rapl" = 1 ] || { echo null && return; }
  local d=$(($2 - $1))
  [ "$d" -lt 0 ] && d=$((d + range))
  awk -v d="$d" -v s="$window" 'BEGIN { printf "%.2f", d / 1e6 / s }'
}

# The process's user plus system clock ticks (fields 14 and 15 of its stat).
ticks() {
  local stat
  stat=$(cat "/proc/$1/stat" 2>/dev/null) || { echo 0 && return; }
  read -ra fields <<<"${stat##*) }"
  echo $((fields[11] + fields[12]))
}

# GPU board power and P-state: the mean of samples every 2 s for $gpuphase.
gpu_sample() {
  command -v nvidia-smi >/dev/null || { echo "null null" && return; }
  local n=$((gpuphase / 2)) out=""
  for _ in $(seq "$n"); do
    out+=$(nvidia-smi --query-gpu=power.draw,pstate --format=csv,noheader,nounits)$'\n'
    sleep 2
  done
  echo "$out" | awk -F', *' 'NF >= 2 { p += $1; n++; s[$2]++ } END {
    best = ""; for (k in s) if (best == "" || s[k] > s[best]) best = k
    printf "%.1f \"%s\"", n ? p / n : 0, best }'
}
