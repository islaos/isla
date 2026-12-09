#!/usr/bin/env bash
# Fake pritunl-client CLI for isla-sandbox: tracks connected profile state in a temp file and simulates PIN/OTP auth on the second profile.
set -euo pipefail

state_file="${XDG_RUNTIME_DIR:-/tmp}/fake-pritunl.state"

read_active() {
  if [ -f "$state_file" ]; then
    cat "$state_file"
  fi
}

cmd="${1:-}"
shift || true

case "$cmd" in
  list)
    active="$(read_active)"
    office_connected=false
    office_run="Inactive"
    office_ip=""
    staging_connected=false
    staging_run="Inactive"
    staging_ip=""
    if [ "$active" = "prof-office" ]; then
      office_connected=true
      office_run="Active"
      office_ip="10.20.0.42/24"
    elif [ "$active" = "prof-staging" ]; then
      staging_connected=true
      staging_run="Active"
      staging_ip="10.21.0.15/24"
    fi
    printf '[{"id":"prof-office","name":"Office (Alice)","system":false,"state":"-","run_state":"%s","connected":%s,"uptime":120,"server_address":"198.51.100.10","client_address":"%s"},{"id":"prof-staging","name":"Staging (Alice)","system":false,"state":"-","run_state":"%s","connected":%s,"uptime":45,"server_address":"198.51.100.20","client_address":"%s"}]\n' \
      "$office_run" "$office_connected" "$office_ip" \
      "$staging_run" "$staging_connected" "$staging_ip"
    ;;
  start)
    id="${1:-}"
    shift || true
    pass=""
    while [ "$#" -gt 0 ]; do
      case "$1" in
        -p|--password)
          pass="${2:-}"
          shift 2 || break
          ;;
        *)
          shift
          ;;
      esac
    done
    if [ "$id" = "prof-staging" ] && [ -z "$pass" ]; then
      rm -f "$state_file"
      exit 0
    fi
    printf '%s' "$id" > "$state_file"
    ;;
  stop)
    rm -f "$state_file"
    ;;
  logs)
    id="${1:-}"
    if [ "$id" = "prof-staging" ]; then
      printf 'AUTH: Received control message: AUTH_FAILED,CRV1:R:fake:bmls:Enter Pin\n'
    fi
    ;;
  *)
    printf 'Unknown command: %s\n' "$cmd" >&2
    exit 1
    ;;
esac
