#!/usr/bin/env bash
# Applies Focus as root, every minute and on each change: reads config.json (time off included), locked.json and pause-until, rewrites the marked block of /etc/hosts, and writes status.json.
#
# The rules are focus-state.jq's. Inside the window the block is up unless
# a pause runs, and the config is kept widened in locked.json (root's), so
# removing a line from config.json by hand unblocks nothing until the
# window ends. Sockets to newly blocked sites are dropped, since open tabs
# keep their connections past a DNS change. ISLA_FOCUS_DIR,
# ISLA_FOCUS_HOSTS and ISLA_FOCUS_NOW move the folder, the hosts file and
# the clock for tests (the unit sets none of them); ISLA_FOCUS_USER owns
# the config it seeds.
set -euo pipefail

dir=${ISLA_FOCUS_DIR:-/var/lib/focus}
hosts=${ISLA_FOCUS_HOSTS:-/etc/hosts}
owner=${ISLA_FOCUS_USER:-}
filter=${ISLA_FOCUS_JQ:-$(dirname "$0")/focus-state.jq}
now=${ISLA_FOCUS_NOW:-$(date +%s)}
begin='# focus-block begin'
finish='# focus-block end'
subdomains=(www m mobile old new api np i sh gateway)

# A file's JSON when it is a plain file (no link) under 64 KiB, else null.
read_json() {
  local f=$1
  if [ -f "$f" ] && [ ! -L "$f" ] && [ "$(stat -c %s "$f")" -le 65536 ] && jq -e . "$f" >/dev/null 2>&1; then
    jq -c . "$f"
  else
    echo null
  fi
}

# Replaces $1 with stdin through a temporary file beside it, owned by $2
# when given.
write_file() {
  local target=$1 by=${2:-} tmp
  tmp=$(mktemp "$(dirname "$target")/.focus.XXXXXX")
  cat >"$tmp"
  chmod 0644 "$tmp"
  if [ -n "$by" ]; then
    chown "$by" "$tmp"
  fi
  mv -f "$tmp" "$target"
}

# The pause the user wrote: a plain epoch, else 0.
read_pause() {
  local f=$dir/pause-until p=""
  [ -f "$f" ] && [ ! -L "$f" ] && p=$(head -c 32 "$f" | tr -d '[:space:]')
  [[ $p =~ ^[0-9]{1,12}$ ]] && echo "$p" || echo 0
}

# The hosts lines for the blocked sites: each with its subdomains, to
# 0.0.0.0 and ::. Names are checked again, though jq checked them.
block_lines() {
  local site name
  for site in "$@"; do
    [[ $site =~ ^[a-z0-9.-]+$ ]] || continue
    for name in "$site" "${subdomains[@]/%/.$site}"; do
      printf '0.0.0.0 %s\n:: %s\n' "$name" "$name"
    done
  done
}

# Rewrites the marked block of $hosts to $1 (empty: no block), dropping
# the sockets to names it newly blocks.
apply_hosts() {
  local want=$1 have fresh ips="" name
  have=$(sed -n "/^$begin\$/,/^$finish\$/p" "$hosts" | sed '1d;$d')
  [ "$want" = "$have" ] && return 0
  fresh=$(comm -13 <(awk '{print $2}' <<<"$have" | sort -u) <(awk 'NF {print $2}' <<<"$want" | sort -u))
  for name in $fresh; do
    ips+=$(getent ahosts "$name" | cut -d' ' -f1 || true)$'\n'
  done
  {
    sed "/^$begin\$/,/^$finish\$/d" "$hosts"
    if [ -n "$want" ]; then
      printf '%s\n%s\n%s\n' "$begin" "$want" "$finish"
    fi
  } | write_file "$hosts"
  sort -u <<<"$ips" | while read -r ip; do
    if [ -n "$ip" ]; then
      ss -K dst "$ip" >/dev/null 2>&1 || true
    fi
  done
  echo "focus: $([ -n "$want" ] && echo blocked || echo unblocked)"
}

state=$(jq -n -c \
  --argjson cfg "$(read_json "$dir/config.json")" \
  --argjson locked "$(read_json "$dir/locked.json")" \
  --argjson dow "$(date -d "@$now" +%u)" \
  --argjson hm "$((10#$(date -d "@$now" +%H) * 60 + 10#$(date -d "@$now" +%M)))" \
  --argjson now "$now" \
  --argjson pause "$(read_pause)" \
  --arg today "$(date -d "@$now" +%F)" \
  -f "$filter")

if [ ! -e "$dir/config.json" ]; then
  jq '{version: 1} + .seed' <<<"$state" | write_file "$dir/config.json" "$owner"
fi

if [ "$(jq '.locked != null' <<<"$state")" = true ]; then
  jq '.locked' <<<"$state" | write_file "$dir/locked.json"
else
  rm -f "$dir/locked.json"
fi

mapfile -t sites < <(jq -r 'if .status.active then .status.sites[] else empty end' <<<"$state")
apply_hosts "$(block_lines "${sites[@]}")"

jq '.status' <<<"$state" | write_file "$dir/status.json"
