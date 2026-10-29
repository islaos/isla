# isla-mail: the mail helper of the Isla island shell (shell/apps/mail):
# Gmail over IMAP and SMTP with GNOME Online Accounts' tokens. See
# PROTOCOL.md next to this file.
#
# It shells out to gnome-control-center (the Online Accounts panel, which
# the user's profile provides) and xdg-user-dir (the Downloads folder,
# from xdg-user-dirs, which comes with the package).
{
  lib,
  rustPlatform,
  makeWrapper,
  xdg-user-dirs,
}:

rustPlatform.buildRustPackage {
  pname = "isla-mail";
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
    install -Dm644 fixtures/mock.json $out/share/isla-mail/mock.json
    wrapProgram $out/bin/isla-mail \
      --suffix PATH : ${lib.makeBinPath [ xdg-user-dirs ]} \
      --set-default ISLA_MAIL_FIXTURE $out/share/isla-mail/mock.json
  '';

  meta = {
    description = "Mail helper for the Isla island shell";
    mainProgram = "isla-mail";
    platforms = lib.platforms.linux;
  };
}
