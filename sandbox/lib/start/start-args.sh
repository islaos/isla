# isla-sandbox start: parse its command line into the start_* globals.
# prog and die are common.sh's; the start_* switches are read by start.sh and env.sh.
# shellcheck shell=bash disable=SC2154,SC2034

# Sets start_config, the start_with_* switches and start_extra (environment
# entries).
parse_start_args() {
  start_config="" start_logins=0 start_spotify=0 start_extra=()
  start_with_fakes=0 start_with_audio=0 start_with_slow_cpu=0 start_real_paseo=0 start_real_mail=0 start_qml_debug=""
  while [ $# -gt 0 ]; do
    case $1 in
    --with-logins) start_logins=1 ;;
    --with-system-fakes) start_with_fakes=1 ;;
    # Its RTKit requests must reach a fake bus, never the host's RTKit.
    --with-audio) start_with_audio=1 start_with_fakes=1 ;;
    --slow-cpu) start_with_slow_cpu=1 ;;
    --with-real-paseo) start_real_paseo=1 ;;
    --with-real-mail) start_real_mail=1 ;;
    --with-spotify-login)
      start_spotify=1
      start_extra+=("ISLA_SPOTIFY_NO_REFRESH=1")
      ;;
    --devtools)
      [ $# -ge 2 ] || die "--devtools needs a port"
      start_extra+=("QTWEBENGINE_REMOTE_DEBUGGING=127.0.0.1:$2")
      shift
      ;;
    # Quickshell's QML debugger, for qmlprofiler (tools/perf/binding-rate.sh).
    --qml-debug)
      [[ ${2:-} =~ ^[0-9]+$ ]] || die "--qml-debug needs a port"
      start_qml_debug=$2
      shift
      ;;
    --env)
      [[ ${2:-} == ?*=* ]] || die "--env needs KEY=VALUE"
      start_extra+=("$2")
      shift
      ;;
    -*) die "unknown option $1" ;;
    *)
      [ -z "$start_config" ] || die "one CONFIG_DIR only"
      start_config=$1
      ;;
    esac
    shift
  done
  [ -n "$start_config" ] || die "usage: $prog start CONFIG_DIR [--with-logins] [--with-spotify-login] [--with-system-fakes] [--with-audio] [--slow-cpu] [--with-real-paseo] [--with-real-mail] [--devtools PORT] [--qml-debug PORT] [--env K=V]"
  start_config=$(realpath "$start_config")
  [ -f "$start_config/shell.qml" ] || die "$start_config has no shell.qml"
}
