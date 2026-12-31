# isla-sandbox: runs an Isla config in a headless Hyprland of its own (own
# D-Bus session, own XDG dirs, virtual monitors and input), so agents test
# the island without touching the live session. Hyprland and hyprctl come
# from PATH, the session's own; the namespace's tools, the system fakes,
# PipeWire and the slow CPU scope are the package's. Usage: `isla-sandbox help`.
{
  stdenv,
  bash,
  runCommand,
  runtimeShell,
  shellcheck,
  writeShellApplication,
  pkg-config,
  wayland,
  wayland-scanner,
  libxkbcommon,
  wlr-protocols,
  wlrctl,
  coreutils,
  dbus,
  findutils,
  gnugrep,
  gnused,
  grim,
  jq,
  # The fake screen recorder's encoder (tools/recorder/fake-gsr.sh) and
  # the iGPU's VA driver it encodes with, which the host may not install;
  # ffmpeg also makes the fake Steam library's clips (fakes/steam/library.py).
  ffmpeg-headless,
  intel-media-driver,
  libnotify,
  procps,
  systemd,
  util-linux,
  iproute2,
  python3,
  pipewire,
  wireplumber,
  # Packed backups' restic, on local repositories (lib/start/env.sh, write_env).
  restic,
  tini,
  # The in-use fakes' video (fakes/inuse.sh): a test pattern into the
  # sandbox's PipeWire and an app reading it.
  gst_all_1,
  # The checkout's spell checking dictionaries (flake.nix passes the ones
  # converted by Isla's own QtWebEngine), which the sandbox's web views use
  # whatever the live service has (lib/start/env.sh, write_env).
  web-dictionaries,
  linkFarm,
  # The checkout's texts (Isla.I18n), for the same reason: the shell holds only
  # their keys.
  isla-native,
}:
let
  # dbusmock and what its templates (fakes/templates) and the fake driver
  # (fakes/fake.py) import, for --with-system-fakes.
  python = python3.withPackages (ps: [
    ps.python-dbusmock
    ps.dbus-python
    ps.pygobject3
  ]);

  texts = linkFarm "isla-sandbox-texts" {
    "Isla/I18n" = "${isla-native}/lib/qt-6/qml/Isla/I18n";
  };

  # The virtual pointer and keyboard that keep the seat's capabilities.
  input = stdenv.mkDerivation {
    pname = "isla-sandbox-input";
    version = "0.1.0";
    src = ./input.c;
    dontUnpack = true;
    nativeBuildInputs = [
      pkg-config
      wayland-scanner
    ];
    buildInputs = [
      wayland
      libxkbcommon
    ];
    buildPhase = ''
      runHook preBuild
      for xml in \
        ${wlr-protocols}/share/wlr-protocols/unstable/wlr-virtual-pointer-unstable-v1.xml \
        ${wlrctl.src}/protocol/virtual-keyboard-unstable-v1.xml; do
        name=$(basename "$xml" .xml)
        wayland-scanner client-header "$xml" "$name.h"
        wayland-scanner private-code "$xml" "$name.c"
      done
      $CC -O2 -Wall -Wextra -I. -o isla-sandbox-input "$src" ./*-v1.c \
        $(pkg-config --cflags --libs wayland-client xkbcommon)
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      install -Dm755 isla-sandbox-input "$out/bin/isla-sandbox-input"
      runHook postInstall
    '';
  };

  # The entrypoint and the lib/, namespace/ and fakes/ it sources, side by
  # side in the store; the entrypoint finds them from its own path. The VPN,
  # brightness, keyring, screen recorder, xdg-open and rclone (Google
  # Drive) fakes from tools/ join fakes/ (lib/start/env.sh, write_env).
  # Checked like writeShellApplication checks its text, following the sources.
  scripts = runCommand "isla-sandbox-scripts" { nativeBuildInputs = [ shellcheck ]; } ''
    share=$out/share/isla-sandbox
    mkdir -p "$share"
    cp ${./isla-sandbox.sh} "$share/isla-sandbox.sh"
    cp -r ${./lib} "$share/lib"
    cp -r ${./namespace} "$share/namespace"
    cp -r ${./fakes} "$share/fakes"
    chmod -R u+w "$share"
    cp ${../tools/vpn/fake-nordvpn.sh} "$share/fakes/fake-nordvpn.sh"
    cp -r ${../tools/vpn/nordvpn-lib} "$share/fakes/nordvpn-lib"
    cp ${../tools/vpn/fake-pritunl.sh} "$share/fakes/fake-pritunl.sh"
    cp ${../tools/display/fake-ddcutil.sh} "$share/fakes/fake-ddcutil.sh"
    cp ${../tools/wallhaven/fake-secret-tool.sh} "$share/fakes/fake-secret-tool.sh"
    cp ${../tools/recorder/fake-gsr.sh} "$share/fakes/fake-gsr.sh"
    cp ${../tools/open/fake-xdg-open.sh} "$share/fakes/fake-xdg-open.sh"
    cp -r ${../tools/drive} "$share/fakes/drive"
    shellcheck -x "$share/isla-sandbox.sh" "$share"/lib/*.sh "$share"/lib/start/*.sh "$share"/namespace/*.sh "$share"/fakes/*.sh "$share"/fakes/cmd/*.sh "$share"/fakes/nordvpn-lib/*.sh
  '';
in
writeShellApplication {
  name = "isla-sandbox";
  runtimeInputs = [
    input
    bash
    coreutils
    dbus
    findutils
    gnugrep
    gnused
    grim
    jq
    ffmpeg-headless
    libnotify
    procps
    systemd
    util-linux
    iproute2
    python
    restic
    pipewire
    wireplumber
    tini
    gst_all_1.gstreamer
  ];
  text = ''
    export ISLA_SANDBOX_DICTIONARIES=${web-dictionaries}/share/qtwebengine_dictionaries
    export ISLA_SANDBOX_TEXTS=${texts}
    export ISLA_SANDBOX_GST_PLUGINS=${gst_all_1.gstreamer.out}/lib/gstreamer-1.0:${gst_all_1.gst-plugins-base}/lib/gstreamer-1.0:${pipewire}/lib/gstreamer-1.0
    export ISLA_SANDBOX_LIBVA=${intel-media-driver}/lib/dri
    exec ${runtimeShell} ${scripts}/share/isla-sandbox/isla-sandbox.sh "$@"
  '';
}
