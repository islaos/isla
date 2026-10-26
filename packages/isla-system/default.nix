# isla-system: the system helper of the Isla island shell
# (shell/services/core/IslaSystem.qml): the BlueZ pairing agent whose
# requests the island answers, the polkit authentication agent, logind's
# session actions, power profile holds, GameMode's clients, the System
# glance's sampler, Tailscale through tailscaled's LocalAPI, the Wallhaven
# browser, Wallpaper Engine's Steam Workshop (searches, previews, the items
# Steam downloaded), the NixOS switch listener and the Sound page's cards.
# See PROTOCOL.md next to this file.
{
  lib,
  rustPlatform,
}:

rustPlatform.buildRustPackage {
  pname = "isla-system";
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
    description = "System helper for the Isla island shell";
    mainProgram = "isla-system";
    platforms = lib.platforms.linux;
  };
}
