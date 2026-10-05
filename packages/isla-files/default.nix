# isla-files: the Rust core of Isla Files, the island's file manager and
# picker (home/features/desktop/hyprland/isla/files). See DESIGN.md and
# PROTOCOL.md next to this file.
#
# It shells out for what a native decoder would not earn its keep for:
# video thumbnails (ffmpeg), PDF thumbnails (pdftoppm), the Wayland
# clipboard (wl-copy) and scanner discovery (avahi-browse). Those come with
# the package; systemd-run (launching apps in their own scope) is the
# system's.
{
  lib,
  rustPlatform,
  makeWrapper,
  ffmpeg-headless,
  poppler-utils,
  wl-clipboard,
  avahi,
}:

rustPlatform.buildRustPackage {
  pname = "isla-files";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./Cargo.toml
      ./Cargo.lock
      ./build.rs
      ./src
    ];
  };
  cargoLock.lockFile = ./Cargo.lock;

  nativeBuildInputs = [
    makeWrapper
    pkg-config
  ];
  # Extract and compress (src/fs/jobs/archive.rs) link libarchive.
  buildInputs = [ libarchive ];

  postInstall = ''
    wrapProgram $out/bin/isla-files \
      --suffix PATH : ${
        lib.makeBinPath [
          ffmpeg-headless
          poppler-utils
          wl-clipboard
          avahi
        ]
      }
  '';

  meta = {
    description = "File manager and picker core for the Isla island shell";
    mainProgram = "isla-files";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
