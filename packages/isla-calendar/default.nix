# isla-calendar: the calendar helper of the Isla island shell
# (shell/apps/calendar): Google Calendar through GNOME Online Accounts'
# tokens. See PROTOCOL.md next to this file.
#
# It shells out to gnome-control-center (the Online Accounts panel, which
# the user's profile provides) and secret-tool (the ICS address in the
# keyring, from libsecret, which comes with the package).
{
  lib,
  rustPlatform,
  makeWrapper,
  libsecret,
}:

rustPlatform.buildRustPackage {
  pname = "isla-calendar";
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
    install -Dm644 fixtures/mock.json $out/share/isla-calendar/mock.json
    wrapProgram $out/bin/isla-calendar \
      --suffix PATH : ${lib.makeBinPath [ libsecret ]} \
      --set-default ISLA_CALENDAR_FIXTURE $out/share/isla-calendar/mock.json
  '';

  meta = {
    description = "Calendar helper for the Isla island shell";
    mainProgram = "isla-calendar";
    platforms = lib.platforms.linux;
  };
}
