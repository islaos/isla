# Index

Map of the source files, one line each from the file's header comment.
Generated: run `nix run .#quality -- --write-index` after adding,
moving or re-describing a file. Do not edit by hand.

## .

- `flake.nix`: Isla's flake: the shell's modules, its packages and the quality gates.

## icons

- `default.nix`: The "Isla" icon theme: Isla's own drawings of the apps it shows most,
- `generate.py`: Generates Isla's app icons in three styles from one glyph registry.
- `svgpath.py`: Minimal SVG path parser: split into subpaths and bake an affine

## modules

- `home.nix`: Isla under Home Manager: the island shell (Quickshell QML in ../shell) as a
- `nixos.nix`: Isla's system half: the Chrome policy behind the island's app links.

## packages/isla-files

- `build.rs`: Links libarchive (archives in `fs/jobs/archive.rs`). pkg-config finds
- `default.nix`: isla-files: the Rust core of Isla Files, the island's file manager and

## packages/isla-files/src

- `bus.rs`: The core on the session bus: `org.freedesktop.FileManager1` (other apps'
- `entry.rs`: The Entry every command reports for a file (PROTOCOL.md, "Entry").
- `main.rs`: isla-files: the file manager and picker core of the Isla island shell.
- `preview.rs`: Text for Quick Look (`readText`).
- `proto.rs`: The wire: one JSON object per line on stdout, shared by every thread.
- `search.rs`: Filename and content search. PROTOCOL.md, "Search, recents".
- `thumbs.rs`: Freedesktop thumbnails ($XDG_CACHE_HOME/thumbnails). PROTOCOL.md,

## packages/isla-files/src/fs

- `clip.rs`: The Wayland clipboard through `wl-copy`: file lists as
- `jobs.rs`: Long file operations (copy, move, trash, delete, restore, empty trash,
- `list.rs`: Browsing: `list`, `stat`, `du`, `complete`.
- `mod.rs`: Browsing and file operations. PROTOCOL.md, "Browsing", "Operations",
- `names.rs`: Free names for new files: Nautilus-style "keep both" copies
- `openwith.rs`: Open with: desktop entries, `mimeapps.list` defaults and associations,
- `places.rs`: The sidebar: home, recent, XDG user directories, removable drives
- `recents.rs`: Recent files from `$XDG_DATA_HOME/recently-used.xbel` (the file GTK
- `shelf.rs`: The shelf: files collected from anywhere, kept in
- `sys.rs`: Small system helpers shared by the fs modules: XDG base directories,
- `trash.rs`: The freedesktop Trash specification 1.0: the home trash for files on its
- `watch.rs`: Change events: `dirChanged` for the watched directories and the trash

## packages/isla-files/src/fs/jobs

- `archive.rs`: Archives as jobs: `extract` unpacks whatever libarchive reads (zip, tar

## packages/isla-files/src/print

- `http.rs`: One HTTP/1.1 exchange on a stream we open ourselves, for the two places
- `ipp.rs`: A small IPP codec (RFC 8010): enough of the binary encoding to talk to
- `mod.rs`: Printing over IPP to the local CUPS. PROTOCOL.md, "Print".

## packages/isla-files/src/scan

- `escl.rs`: eSCL (AirScan): finding scanners with avahi-browse, reading their
- `mod.rs`: Scanning over eSCL. PROTOCOL.md, "Scan".
- `pdf.rs`: A minimal PDF writer for scanned pages: one page per JPEG, embedded as

## packages/quickshell-webengine

- `default.nix`: Quickshell with QtWebEngine, for the island's WhatsApp view

## sandbox

- `default.nix`: isla-sandbox: runs an Isla config in a headless Hyprland of its own (own
- `isla-sandbox.sh`: isla-sandbox: run an Isla config in its own headless Hyprland, so it can be

## scripts/quality

- `check.py`: Quality gates entrypoint: runs every rule and compares against the baseline.
- `clippy.nix`: Clippy over a buildRustPackage crate, offline on its vendored Cargo.lock
- `config.py`: Loads quality.toml and lists the repo files the rules look at.
- `default.nix`: The quality checker as one command, `quality`, with every tool it calls.
- `linters.py`: External linters, each reduced to a warning count per file.
- `metrics.py`: Size rules: code lines per file (tokei), lines and complexity per function (lizard).
- `qml.py`: Finds the JavaScript in QML: `function` bodies and `onFoo: { ... }` handlers.
- `ratchet.py`: The baseline: known violations may stay, but only ever shrink.
- `structure.py`: Structure rules: files per directory, naming, file headers and INDEX.md.

## shell

- `IslaWindow.qml`: (no header yet)
- `shell.qml`: The WhatsApp view is a WebEngineView: Quickshell has to prepare

## shell/components

- `Activity.qml`: (no header yet)
- `Artwork.qml`: (no header yet)
- `CircleButton.qml`: (no header yet)
- `Glyph.qml`: (no header yet)
- `IslaShape.qml`: (no header yet)
- `Reveal.qml`: (no header yet)
- `Spring.qml`: (no header yet)
- `VolumeWheel.qml`: (no header yet)
- `Waveform.qml`: (no header yet)

## shell/files

- `ConfirmSheet.qml`: (no header yet)
- `ConflictSheet.qml`: (no header yet)
- `ContextMenu.qml`: (no header yet)
- `DeskButton.qml`: (no header yet)
- `FileGrid.qml`: (no header yet)
- `FileIcons.qml`: (no header yet)
- `FileList.qml`: (no header yet)
- `FileThumb.qml`: (no header yet)
- `Files.qml`: (no header yet)
- `FilesView.qml`: (no header yet)
- `FolderModel.qml`: (no header yet)
- `IconButton.qml`: (no header yet)
- `ItemMouse.qml`: (no header yet)
- `JobStrip.qml`: (no header yet)
- `KeyHint.qml`: (no header yet)
- `MenuPanel.qml`: (no header yet)
- `PathBar.qml`: (no header yet)
- `PickBud.qml`: (no header yet)
- `PickButton.qml`: (no header yet)
- `PickChip.qml`: (no header yet)
- `PickHint.qml`: (no header yet)
- `PickSpinner.qml`: (no header yet)
- `PickerTray.qml`: (no header yet)
- `PrintSegmented.qml`: (no header yet)
- `PrintSheet.qml`: (no header yet)
- `PropertiesSheet.qml`: (no header yet)
- `QuickLook.qml`: (no header yet)
- `QuickLookMedia.qml`: (no header yet)
- `RenameField.qml`: (no header yet)
- `RubberBand.qml`: (no header yet)
- `ScanView.qml`: (no header yet)
- `SearchPanel.qml`: (no header yet)
- `Sheet.qml`: (no header yet)
- `ShelfPanel.qml`: (no header yet)
- `Sidebar.qml`: (no header yet)

## shell/scripts

- `spotify-auth.py`: Spotify sign-in for the island: Authorization Code with PKCE.

## shell/services

- `AppIcons.qml`: (no header yet)
- `AppIndex.qml`: (no header yet)
- `Clock.qml`: (no header yet)
- `IslaState.qml`: (no header yet)
- `Media.qml`: (no header yet)
- `NotificationCenter.qml`: (no header yet)
- `Osd.qml`: (no header yet)
- `SystemStatus.qml`: (no header yet)
- `Theme.qml`: (no header yet)
- `Weather.qml`: (no header yet)
- `Windows.qml`: (no header yet)

## shell/slack

- `Slack.qml`: (no header yet)
- `SlackView.qml`: (no header yet)
- `isla.css`: (no header yet)
- `isla.js`: (no header yet)

## shell/spotify

- `Browser.qml`: (no header yet)
- `CoverArt.qml`: (no header yet)
- `Icons.qml`: (no header yet)
- `MiniPlayer.qml`: (no header yet)
- `MockBackend.js`: (no header yet)
- `NowPlaying.qml`: (no header yet)
- `ResultRow.qml`: (no header yet)
- `Scrubber.qml`: (no header yet)
- `SetupCard.qml`: (no header yet)
- `Spotify.qml`: (no header yet)
- `SpotifyView.qml`: (no header yet)

## shell/spotify/dev

- `test.qml`: (no header yet)
- `test_auth.py`: Tests for scripts/spotify-auth.py against a fake accounts server.

## shell/views

- `AppDock.qml`: (no header yet)
- `CompactView.qml`: (no header yet)
- `ExpandedView.qml`: (no header yet)
- `LauncherView.qml`: (no header yet)
- `LayoutOsdView.qml`: (no header yet)
- `MediaCard.qml`: (no header yet)
- `NotificationHistory.qml`: (no header yet)
- `NotificationView.qml`: (no header yet)
- `TrackPeekView.qml`: (no header yet)
- `TrayMenu.qml`: (no header yet)
- `VolumeOsdView.qml`: (no header yet)
- `WorkspaceStrip.qml`: (no header yet)

## shell/whatsapp

- `WhatsApp.qml`: (no header yet)
- `WhatsAppView.qml`: (no header yet)
- `isla.css`: (no header yet)
- `isla.js`: (no header yet)
