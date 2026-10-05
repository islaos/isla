# isla-sandbox: runs an Isla config in a headless Hyprland of its own (own
# D-Bus session, own XDG dirs, virtual monitors and input), so agents test
# the island without touching the live session. Hyprland and hyprctl come
# from PATH, the session's own. Usage: `isla-sandbox help`.
{
  stdenv,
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
  libnotify,
  procps,
  systemd,
  util-linux,
}:
let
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
in
writeShellApplication {
  name = "isla-sandbox";
  runtimeInputs = [
    input
    coreutils
    dbus
    findutils
    gnugrep
    gnused
    grim
    jq
    libnotify
    procps
    systemd
    util-linux
  ];
  text = builtins.readFile ./isla-sandbox.sh;
}
