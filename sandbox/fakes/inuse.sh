# isla-sandbox in-use fakes: an app recording the microphone, a camera read through PipeWire or held open as a stand-in device, and a screen share, for the in-use dots and the "In use" group.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154
#
# Everything runs on the sandbox's own PipeWire (--with-audio) or under
# its directory: never the host's devices or PipeWire. The video fakes are
# GStreamer pipelines (the package sets ISLA_SANDBOX_GST_PLUGINS): a test
# pattern provided as a Video/Source node, and a consumer whose
# application.name is the app's. A screen share's source is named as
# xdg-desktop-portal-hyprland 1.4 names it: `media.name` is
# `xdph-streaming-...` (pw_stream_new's name) and `node.name` is the
# client's default, never set. The stand-in camera
# is `$DIR/cameras/video0`, a plain file the sandbox's isla-system watches
# (ISLA_SYSTEM_VIDEO_DIR, start.sh); a holder process named after the app
# keeps it open.

# The sandbox's processes carrying `isla-sandbox.KIND=NAME` in their
# command line, NAME exactly or every one with --all; "PID NAME" lines.
fake_pids() {
  local kind=$1 want=$2 p name
  for p in $(pgrep -f -- "isla-sandbox[.]$kind=" || true); do
    { tr '\0' '\n' <"/proc/$p/environ"; } 2>/dev/null | grep -qxF "ISLA_SANDBOX_OWNED=$sandbox" || continue
    name=$({ tr '\0' '\n' <"/proc/$p/cmdline"; } 2>/dev/null | sed -n "s/.*isla-sandbox\\.$kind=\\([A-Za-z0-9._-]*\\).*/\\1/p" | head -n 1)
    if [ "$want" = --all ] || [ "$name" = "$want" ]; then
      echo "$p $name"
    fi
  done
}

fake_stop() {
  local p
  p=$(fake_pids "$1" "$2" | cut -d' ' -f1)
  [ -n "$p" ] || die "no $1 fake named $2"
  # shellcheck disable=SC2086
  kill $p
}

need_audio() {
  [ -S "$sandbox/r/pipewire-0" ] || die "no sandbox audio: start the sandbox with --with-audio"
}

fake_name() {
  [[ $1 =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "usage: $prog fake $2 (NAME: letters, digits, . _ -)"
}

gst() {
  in_sandbox env "GST_PLUGIN_SYSTEM_PATH_1_0=${ISLA_SANDBOX_GST_PLUGINS:-}" "GST_REGISTRY_1_0=$sandbox/cache/gst-registry.bin" \
    setsid "$(resolve gst-launch-1.0)" -q "$@" >>"$sandbox/fakes-video.log" 2>&1 </dev/null &
}

# A test pattern as a Video/Source, and APP reading it. PROPS names the
# source (a camera's node.name, a share's media.name); both carry
# isla-sandbox.KIND=APP, by which the source is found. The reader targets
# its serial and says it is video (pipewiresrc alone is
# Stream/Input/Unknown until it negotiates, which WirePlumber never links
# to a Video/Source).
video_pair() {
  local kind=$1 props=$2 app=$3 serial=""
  gst videotestsrc is-live=true pattern=ball ! video/x-raw,width=320,height=240,framerate=5/1 ! \
    pipewiresink mode=provide "stream-properties=props,media.class=Video/Source,$props,isla-sandbox.$kind=$app"
  for _ in $(seq 50); do
    serial=$(in_sandbox pw-dump 2>/dev/null | jq -r --arg app "$app" --arg kind "isla-sandbox.$kind" \
      '.[] | .info.props? // {} | select(.[$kind] == $app and .["media.class"] == "Video/Source") | .["object.serial"]' | head -n 1)
    [ -n "$serial" ] && break
    sleep 0.1
  done
  [ -n "$serial" ] || die "the fake $kind source for $app did not show up"
  gst pipewiresrc "target-object=$serial" \
    "stream-properties=props,media.type=Video,media.category=Capture,media.class=Stream/Input/Video,application.name=$app,media.name=$app,isla-sandbox.$kind=$app" ! fakesink
}

# fake capture [list] | add NAME | remove NAME: NAME records the Desk
# microphone into /dev/null. A file, not --raw to stdout: raw capture
# leaves the null source failing to start every few seconds.
cmd_capture() {
  local action=${1:-list} name=${2:-}
  need_audio
  [ "$action" = list ] || fake_name "$name" "capture add|remove NAME"
  case $action in
  add)
    [ -z "$(fake_pids capture "$name")" ] || die "$name already records"
    in_sandbox setsid "$(resolve pw-record)" --rate 48000 --channels 2 --format s16 \
      --target isla-desk-microphone \
      -P "{ application.name = \"$name\" media.name = \"$name\" isla-sandbox.capture=$name }" /dev/null \
      >/dev/null 2>&1 </dev/null &
    ;;
  remove) fake_stop capture "$name" ;;
  list) fake_pids capture --all | cut -d' ' -f2- ;;
  *) die "usage: $prog fake capture [list] | add NAME | remove NAME" ;;
  esac
}

# fake camera [list] | add NAME | remove NAME | open NAME | close NAME:
# add and remove a PipeWire camera NAME reads; open and close the
# stand-in device NAME holds (the V4L2 path).
cmd_camera() {
  local action=${1:-list} name=${2:-}
  [ "$action" = list ] || fake_name "$name" "camera add|remove|open|close NAME"
  case $action in
  add) need_audio && video_pair camera "node.name=isla-fake-camera-$name,node.description=isla-fake-camera-$name" "$name" ;;
  remove) fake_stop camera "$name" ;;
  open)
    [ -z "$(fake_pids holder "$name")" ] || die "$name already holds the camera"
    touch "$sandbox/cameras/video0"
    in_sandbox setsid "$(resolve python3)" -c \
      'import signal, sys; open("/proc/self/comm", "w").write(sys.argv[1]); f = open(sys.argv[2], "rb"); signal.pause()' \
      "$name" "$sandbox/cameras/video0" "isla-sandbox.holder=$name" >/dev/null 2>&1 </dev/null &
    ;;
  close) fake_stop holder "$name" ;;
  list) fake_pids camera --all | cut -d' ' -f2- | sort -u && fake_pids holder --all | sed 's/^[0-9]* /open: /' ;;
  *) die "usage: $prog fake camera [list] | add NAME | remove NAME | open NAME | close NAME" ;;
  esac
}

# fake share [list] | add NAME | remove NAME: NAME reads a stream named
# like xdg-desktop-portal-hyprland's.
cmd_share() {
  local action=${1:-list} name=${2:-}
  [ "$action" = list ] || fake_name "$name" "share add|remove NAME"
  case $action in
  add) need_audio && video_pair share "media.name=xdph-streaming-$name" "$name" ;;
  remove) fake_stop share "$name" ;;
  list) fake_pids share --all | cut -d' ' -f2- | sort -u ;;
  *) die "usage: $prog fake share [list] | add NAME | remove NAME" ;;
  esac
}
