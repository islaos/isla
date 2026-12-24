# isla-files: the Rust core of Isla Files, the island's file manager and
# picker (shell/apps/files). See DESIGN.md and
# PROTOCOL.md next to this file.
#
# It shells out for what a native decoder would not earn its keep for:
# video thumbnails (ffmpeg), PDF thumbnails (pdftoppm), the Wayland
# clipboard (wl-copy), scanner discovery (avahi-browse), Google Drive
# (rclone; ISLA_RCLONE replaces it) and its Packed backups (restic;
# ISLA_RESTIC replaces it). Those come with the package; systemd-run
# (launching apps in their own scope, and backup runs) and fusermount3
# (restic's mounts, /run/wrappers/bin) are the system's. The thumbnail
# tools parse untrusted files, so they run in bubblewrap (also on its
# PATH), jailed by isla-files itself (src/thumbs/sandbox/).
#
# It also ships the desktop integration (bus/): the xdg-desktop-portal
# FileChooser backend `isla.portal`, D-Bus activation files for it and for
# org.freedesktop.FileManager1 (both wake the running island, whose core
# owns the names), and `isla-files.desktop`, the folder handler.
{
  lib,
  rustPlatform,
  makeWrapper,
  pkg-config,
  libarchive,
  ffmpeg-headless,
  poppler-utils,
  bubblewrap,
  wl-clipboard,
  avahi,
  rclone,
  restic,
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
      ./tests
    ];
  };
  cargoLock.lockFile = ./Cargo.lock;

  nativeBuildInputs = [
    makeWrapper
    pkg-config
  ];
  # Extract and compress (src/fs/jobs/archive/) link libarchive.
  buildInputs = [ libarchive ];
  # The packed backups' tests run the real restic on local repositories.
  nativeCheckInputs = [ restic ];

  postInstall = ''
    wrapProgram $out/bin/isla-files \
      --suffix PATH : ${
        lib.makeBinPath [
          ffmpeg-headless
          poppler-utils
          bubblewrap
          wl-clipboard
          avahi
          rclone
          restic
        ]
      }

    install -Dm644 /dev/stdin $out/share/xdg-desktop-portal/portals/isla.portal <<EOF
    [portal]
    DBusName=org.freedesktop.impl.portal.desktop.isla
    Interfaces=org.freedesktop.impl.portal.FileChooser
    UseIn=Hyprland
    EOF

    for name in org.freedesktop.FileManager1 org.freedesktop.impl.portal.desktop.isla; do
      install -Dm644 /dev/stdin $out/share/dbus-1/services/$name.service <<EOF
    [D-BUS Service]
    Name=$name
    Exec=$out/bin/isla-files wake $name
    EOF
    done

    install -Dm644 /dev/stdin $out/share/applications/isla-files.desktop <<EOF
    [Desktop Entry]
    Type=Application
    Name=Files
    GenericName=File Manager
    Comment=Browse files in the island
    Icon=isla-files
    Exec=$out/bin/isla-files open %U
    Terminal=false
    Categories=System;FileTools;FileManager;
    Keywords=folder;manager;explore;disk;filesystem;
    MimeType=inode/directory;x-directory/normal;
    EOF
  '';

  meta = {
    description = "File manager and picker core for the Isla island shell";
    mainProgram = "isla-files";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
