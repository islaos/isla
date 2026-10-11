# isla-paseo: the Paseo helper of the Isla island shell
# (shell/services/paseo): the Paseo daemon's agents, their prompts and the
# island's answers, over the daemon's WebSocket. See PROTOCOL.md next to
# this file.
{
  lib,
  rustPlatform,
  makeWrapper,
}:

rustPlatform.buildRustPackage {
  pname = "isla-paseo";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./Cargo.toml
      ./Cargo.lock
      ./src
      ./fixtures
    ];
  };
  cargoLock.lockFile = ./Cargo.lock;

  nativeBuildInputs = [ makeWrapper ];

  # The fake mode's default fixture (PROTOCOL.md, "Fake mode").
  postInstall = ''
    install -Dm644 fixtures/agents.json $out/share/isla-paseo/agents.json
    wrapProgram $out/bin/isla-paseo \
      --set-default ISLA_PASEO_FIXTURE $out/share/isla-paseo/agents.json
  '';

  meta = {
    description = "Paseo helper for the Isla island shell";
    mainProgram = "isla-paseo";
    platforms = lib.platforms.linux;
  };
}
