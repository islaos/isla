# isla-sandbox audio: a private PipeWire, WirePlumber and pipewire-pulse in
# the sandbox's runtime dir, with null devices only, and `fake stream`, the
# app streams that play into them.
# sandbox and prog are globals of isla-sandbox.sh and common.sh.
# shellcheck shell=bash disable=SC2154

# Complete configs under $DIR/audio, the only place PipeWire
# (PIPEWIRE_CONFIG_DIR) and WirePlumber (WIREPLUMBER_CONFIG_DIR, both set by
# write_env) look, so no drop-in of the host's /etc or ~/.config loads: the
# package's stock files, plus two null sinks and a null source, and
# WirePlumber with no hardware monitors, so the sandbox never opens the
# real sound cards, Bluetooth audio or cameras, without logind and device
# reservation. RTKit is asked for on the system bus, which --with-audio
# makes the fakes' (start.sh), where nothing answers.
write_audio_conf() {
  local share pw=$sandbox/audio/pipewire wp=$sandbox/audio/wireplumber
  share=$(dirname "$(dirname "$(readlink -f "$(resolve pipewire)")")")/share
  mkdir -p "$pw" "$wp"
  cp "$share"/pipewire/*.conf "$pw/"
  share=$(dirname "$(dirname "$(readlink -f "$(resolve wireplumber)")")")/share
  cp "$share/wireplumber/wireplumber.conf" "$wp/"
  chmod -R u+w "$sandbox/audio"
  mkdir -p "$pw/pipewire.conf.d" "$pw/pipewire-pulse.conf.d" "$wp/wireplumber.conf.d"
  cat >"$pw/pipewire.conf.d/isla-sandbox.conf" <<'EOF'
context.properties = { module.rt = false module.x11.bell = false module.jackdbus-detect = false }
context.objects = [
  { factory = adapter args = { factory.name = support.null-audio-sink node.name = isla-studio-speakers
      node.description = "Studio speakers" media.class = Audio/Sink audio.position = [ FL FR ]
      monitor.channel-volumes = true object.linger = true priority.session = 1100 } }
  { factory = adapter args = { factory.name = support.null-audio-sink node.name = isla-headset
      node.description = "Headset" media.class = Audio/Sink audio.position = [ FL FR ]
      monitor.channel-volumes = true object.linger = true priority.session = 1000 } }
  { factory = adapter args = { factory.name = support.null-audio-sink node.name = isla-desk-microphone
      node.description = "Desk microphone" media.class = Audio/Source audio.position = [ FL FR ]
      monitor.channel-volumes = true object.linger = true priority.session = 1000 } }
]
EOF
  echo 'context.properties = { module.rt = false }' >"$pw/pipewire-pulse.conf.d/isla-sandbox.conf"
  cat >"$wp/wireplumber.conf.d/isla-sandbox.conf" <<'EOF'
wireplumber.profiles = {
  main = {
    hardware.audio = disabled
    hardware.bluetooth = disabled
    hardware.video-capture = disabled
    monitor.alsa = disabled
    monitor.alsa-midi = disabled
    monitor.bluez = disabled
    monitor.bluez-midi = disabled
    monitor.v4l2 = disabled
    monitor.libcamera = disabled
    support.logind = disabled
    support.reserve-device = disabled
    monitor.alsa.reserve-device = disabled
    monitor.bluez.seat-monitoring = disabled
  }
}
EOF
}

start_audio() {
  write_audio_conf
  in_sandbox setsid "$(resolve pipewire)" >"$sandbox/pipewire.log" 2>&1 </dev/null &
  for _ in $(seq 50); do
    [ -S "$sandbox/r/pipewire-0" ] && break
    sleep 0.1
  done
  in_sandbox setsid "$(resolve wireplumber)" >"$sandbox/wireplumber.log" 2>&1 </dev/null &
  in_sandbox setsid "$(resolve pipewire-pulse)" >"$sandbox/pipewire-pulse.log" 2>&1 </dev/null &
  # Ready once WirePlumber has picked the default sink.
  for _ in $(seq 100); do
    in_sandbox wpctl inspect @DEFAULT_AUDIO_SINK@ >/dev/null 2>&1 && return 0
    sleep 0.1
  done
  tail -n 5 "$sandbox/pipewire.log" "$sandbox/wireplumber.log" >&2 || true
  die "the sandbox's PipeWire did not come up, logs above"
}

# The sandbox's pw-play processes playing stream $1 exactly, or every
# stream with --all; prints "PID NAME" lines.
stream_pids() {
  local p name
  for p in $(pgrep -f -- 'isla-sandbox[.]stream = ' || true); do
    { tr '\0' '\n' <"/proc/$p/environ"; } 2>/dev/null | grep -qxF "ISLA_SANDBOX_OWNED=$sandbox" || continue
    name=$({ tr '\0' '\n' <"/proc/$p/cmdline"; } 2>/dev/null |
      sed -n 's/.*isla-sandbox\.stream = "\([^"]*\)".*/\1/p')
    if [ "$1" = --all ] || [ "$name" = "$1" ]; then
      echo "$p $name"
    fi
  done
}

# fake stream [list] | add NAME | remove NAME: endless silence from an app
# called NAME (application.name), which shows in the mixer like any app.
cmd_stream() {
  local action=${1:-list} name=${2:-} p
  [ -S "$sandbox/r/pipewire-0" ] || die "no sandbox audio: start the sandbox with --with-audio"
  [ "$action" = list ] || [[ $name =~ ^[A-Za-z0-9][A-Za-z0-9\ ._-]*$ ]] ||
    die "usage: $prog fake stream add|remove NAME (letters, digits, space, . _ -)"
  case $action in
  add)
    [ -z "$(stream_pids "$name")" ] || die "a stream named $name already plays"
    in_sandbox setsid "$(resolve pw-play)" --raw --rate 48000 --channels 2 --format s16 \
      -P "{ application.name = \"$name\" media.name = \"$name\" isla-sandbox.stream = \"$name\" }" - \
      </dev/zero >/dev/null 2>&1 &
    ;;
  remove)
    p=$(stream_pids "$name" | cut -d' ' -f1)
    [ -n "$p" ] || die "no stream named $name"
    # shellcheck disable=SC2086
    kill $p
    ;;
  list)
    stream_pids --all | cut -d' ' -f2-
    ;;
  *) die "usage: $prog fake stream [list] | add NAME | remove NAME" ;;
  esac
}
