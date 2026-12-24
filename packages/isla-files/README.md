# isla-files

The Rust process behind Isla Files: everything that touches the file system, devices or the network.

It reads one JSON request per line from stdin and writes replies and events to stdout. `main.rs` offers each request to the modules in turn until one takes it. Long work replies at once with an id and reports through events. Other apps reach it over D-Bus, as the desktop's file manager and file chooser.

- Commands and events: [`PROTOCOL.md`](PROTOCOL.md)
- Decisions: [`DESIGN.md`](DESIGN.md)
- The screens: [`shell/apps/files`](../../shell/apps/files/README.md)
- Tests: `cargo test` here; the thumbnail sandbox's run in the flake check `isla-files-sandbox`

<!-- pages:start -->

## Modules

- [`src/drive/`](src/drive/README.md): Google Drive through rclone: accounts as places, browsing, copies, previews and folder backups.
- [`src/fs/`](src/fs/README.md): Local files: listing and sorting folders, places, trash, recents, the shelf, watching for changes and opening files.
- [`src/thumbs/`](src/thumbs/README.md): Thumbnails in the freedesktop cache, shared with other file managers.

## Small folders

- `src/bus/`: The core on the session bus: `org.freedesktop.FileManager1` (other apps' "Show in folder") and the xdg-desktop-portal FileChooser backend (`org.freedesktop.impl.portal.FileChooser`, every app's file dialog).
- `src/entry/`: The kind and MIME type of a file from its name, and the entry's tests.
- `src/print/`: Printing over IPP to the local CUPS.
- `src/proto/`: Tests of the protocol's lines.
- `src/scan/`: Scanning over eSCL.
- `src/search/`: Filename and content search.
- `tests/`: End to end tests: packed backups, Drive previews and backup runs.

## Files

- `build.rs`: Links libarchive (archives in `fs/jobs/archive/`). pkg-config finds it when it is on PKG_CONFIG_PATH; the Nix build's cc wrapper finds it either way.
- `default.nix`: isla-files: the Rust core of Isla Files, the island's file manager and picker (shell/apps/files).
- `src/entry.rs`: The Entry every command reports for a file (PROTOCOL.md, "Entry").
- `src/main.rs`: isla-files: the file manager and picker core of the Isla island shell.
- `src/preview.rs`: Text for Quick Look (`readText`), of local files and Drive files.
- `src/proto.rs`: The wire: one JSON object per line on stdout, shared by every thread.

<!-- pages:end -->
