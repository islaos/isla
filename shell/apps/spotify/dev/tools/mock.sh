# Shared by the Spotify scene tools: the design mock's static server, its agent-browser session and
# the island rects (rects.json), each taken from the mock page in static mode.
# shellcheck shell=bash

MOCK_PORT=${MOCK_PORT:-8491}
MOCK_URL="http://127.0.0.1:$MOCK_PORT/index.html"
RECTS="$OUT_DIR/rects.json"
FALLBACK_RECT='{"x":970,"y":40,"w":620,"h":480}'
export AGENT_BROWSER_SESSION=${AGENT_BROWSER_SESSION:-spotifycompare}
SERVER_PID=""
BROWSER_USED=""

ab() { agent-browser "$@"; }

# Serves the mock unless something already answers on the port; mock_down stops only ours.
mock_up() {
  curl -fs -o /dev/null "$MOCK_URL" && return
  python3 "$MOCK_DIR/tools/serve.py" "$MOCK_PORT" &
  SERVER_PID=$!
  local n
  for n in $(seq 50); do
    curl -fs -o /dev/null "$MOCK_URL" && return
    sleep 0.1
  done
  die "the mock server did not start on $MOCK_PORT ($n tries)"
}

mock_down() {
  if [[ -n $BROWSER_USED ]]; then ab close >/dev/null 2>&1 || true; fi
  if [[ -n $SERVER_PID ]]; then kill "$SERVER_PID" 2>/dev/null || true; fi
  BROWSER_USED="" SERVER_PID=""
}

# Viewport at the monitor's size.
mock_viewport() {
  BROWSER_USED=1
  if [[ $1 == DP-4 ]]; then ab set viewport 1920 1080 >/dev/null; else ab set viewport 2560 1440 >/dev/null; fi
}

# Opens a mock URL fresh and waits for the scene to be ready.
mock_open() {
  ab open about:blank >/dev/null
  ab open "$1" >/dev/null
  ab wait "html[data-ready]" >/dev/null
}

# agent-browser prints eval results as a JSON string; this unwraps it.
mock_eval() { ab eval "$1" | jq -r .; }

# Fills the rect cache for the scenes named, asking the mock page (static mode) for each missing
# one. Runs in the calling shell, so mock_down sees the server and browser it started.
ensure_rects() {
  local id rect
  mkdir -p "$OUT_DIR"
  [[ -s $RECTS ]] || echo '{}' >"$RECTS"
  for id in "$@"; do
    [[ -n $(jq -c --arg id "$id" '.[$id] // empty' "$RECTS") ]] && continue
    mock_up
    mock_viewport "${SCENE_MON[$id]}"
    rect=""
    if mock_open "$MOCK_URL?static=1#$id"; then
      rect=$(mock_eval 'JSON.stringify(window.__scene && window.__scene.island)' 2>/dev/null || true)
    fi
    if [[ $rect == \{* ]]; then
      jq --arg id "$id" --argjson r "$rect" '.[$id] = $r' "$RECTS" >"$RECTS.tmp" && mv "$RECTS.tmp" "$RECTS"
    else
      echo "no island rect for $id from the mock" >&2
    fi
  done
}

# The island rect of scene $1 ({x,y,w,h} on its monitor) from the cache, else the fallback.
scene_rect() {
  local rect=""
  [[ -s $RECTS ]] && rect=$(jq -c --arg id "$1" '.[$id] // empty' "$RECTS")
  echo "${rect:-$FALLBACK_RECT}"
}

# The crop of scene $1: its island rect plus 40 px, clamped to the monitor, as "x y w h".
scene_crop() {
  local rect mw=2560 mh=1440
  rect=$(scene_rect "$1")
  [[ ${SCENE_MON[$1]} == DP-4 ]] && mw=1920 mh=1080
  jq -r --argjson mw "$mw" --argjson mh "$mh" '
    def clamp(a; b): if . < a then a elif . > b then b else . end;
    (.x - 40 | clamp(0; $mw)) as $x | (.y - 40 | clamp(0; $mh)) as $y
    | [$x, $y, ((.x + .w + 40 | clamp(0; $mw)) - $x), ((.y + .h + 40 | clamp(0; $mh)) - $y)]
    | map(tostring) | join(" ")' <<<"$rect"
}

# Crops image $1 to "x y w h" ($2) into $3.
crop_to() {
  local x y w h
  read -r x y w h <<<"$2"
  magick "$1" -crop "${w}x${h}+${x}+${y}" +repage "$3"
}
