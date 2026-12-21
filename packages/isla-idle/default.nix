# isla-idle: Isla's idle daemon (isla-idle.service). It replaces hypridle:
# logind's Lock and sleep, Lock after and Turn off monitors after through
# the Wayland idle-notify protocol, and the idle inhibitors Wayland clients,
# D-Bus (org.freedesktop.ScreenSaver) and systemd hold.
{
  lib,
  rustPlatform,
}:

rustPlatform.buildRustPackage {
  pname = "isla-idle";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./Cargo.toml
      ./Cargo.lock
      ./src
    ];
  };
  cargoLock.lockFile = ./Cargo.lock;

  meta = {
    description = "Idle daemon of the Isla island shell";
    mainProgram = "isla-idle";
    platforms = lib.platforms.linux;
  };
}
