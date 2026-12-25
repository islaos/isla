# Shared by the Spotify scene tools: paths and helpers; sources scene-tables.sh and scene-steps.sh.
# Its globals are read by the scripts that source it.
# shellcheck shell=bash disable=SC2034

TOOLS_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
MOCK_DIR=${SPOTIFY_MOCK_DIR:-$HOME/isla-mocks/spotify-final}
OUT_DIR=${SPOTIFY_COMPARE_DIR:-/tmp/spotify-compare}
SETTLE_MS=${SETTLE_MS:-1200}
SANDBOX_CMD=${ISLA_SANDBOX_CMD:-isla-sandbox}
# The scene tables in manifest order (SPEC.md section 10).
SCENE_FILES=(now-playing lyrics browse queue-devices setup-states island keyboard components)
# IPC functions of the `spotifydev` target that a step passes through as is.
IPC_VERBS=" reset poll scenario auth latency reduced lyricStrip lyrics open openOn close present browse search page devices select notice next previous playPause "
# The mock's static frames stop its clock; the default position when a scene sets none.
DEFAULT_PROGRESS_MS=65900
# Where `park` leaves the pointer: on the desktop, away from the island, per monitor.
declare -A PARK=([DP - 2]="200 1300" [DP - 4]="2760 1000")

die() {
  echo "error: $*" >&2
  exit 1
}

now_ms() { date +%s%3N; }

sleep_ms() { sleep "$(printf '%d.%03d' $(($1 / 1000)) $(($1 % 1000)))"; }

need_sandbox() {
  [[ -n ${ISLA_SANDBOX:-} ]] || die "ISLA_SANDBOX is not set; run the export lines from isla-sandbox start"
  [[ -d $ISLA_SANDBOX ]] || die "no sandbox at $ISLA_SANDBOX"
}

sbx() { "$SANDBOX_CMD" -s "$ISLA_SANDBOX" "$@"; }

ipc() { sbx qs ipc call spotifydev "$@" >/dev/null; }

# Escapes text for HTML.
html_esc() {
  local s=${1//&/&amp;}
  s=${s//</&lt;}
  printf '%s' "${s//>/&gt;}"
}

# shellcheck source=/dev/null
source "$TOOLS_DIR/scene-tables.sh"
# shellcheck source=/dev/null
source "$TOOLS_DIR/scene-steps.sh"
