# `nordvpn status` as the fake prints it: the server, the traffic and the uptime.
# shellcheck shell=bash

# "1 hour 2 minutes 3 seconds" for a number of seconds.
duration() {
  local s=$1 out="" n unit
  for unit in day:86400 hour:3600 minute:60 second:1; do
    n=$((s / ${unit#*:}))
    s=$((s % ${unit#*:}))
    ((n > 0)) || continue
    out+="$n ${unit%%:*}$([[ $n == 1 ]] || echo s) "
  done
  out="${out:-0 seconds }"
  printf '%s' "${out% }"
}

status() {
  local state c up
  state="$(get state)"
  if [[ "$state" == connecting ]]; then
    echo "Status: Connecting"
    return
  fi
  if [[ "$state" != connected ]]; then
    echo "Status: Disconnected"
    return
  fi
  c="$(get country)"
  up=$(($(date +%s) - $(get since)))
  echo "Status: Connected"
  echo "Server: $(field "$c" 5) #$(field "$c" 2)"
  echo "Hostname: $(field "$c" 1)$(field "$c" 2).nordvpn.com"
  echo "IP: $(field "$c" 4)"
  echo "Country: $(field "$c" 5)"
  echo "City: $(field "$c" 3)"
  echo "Current technology: NORDLYNX"
  echo "Current protocol: UDP"
  echo "Post-quantum VPN: Disabled"
  awk -v s="$up" 'function size(k) { return k >= 1048576 ? sprintf("%.2f GiB", k / 1048576) : k >= 1024 ? sprintf("%.2f MiB", k / 1024) : sprintf("%.2f KiB", k) }
        BEGIN { printf "Transfer: %s received, %s sent\n", size(s * 38 + 120), size(s * 5.6 + 12.4) }'
  echo "Uptime: $(duration "$up")"
}
