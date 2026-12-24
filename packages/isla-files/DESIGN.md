# Isla Files

A file manager and file picker that lives inside the island. The UI is QML
in `shell/apps/files/`; everything that touches the
file system, devices or the network is `isla-files`, the Rust core in this
directory. QML stays thin: it renders what the core reports and sends user
intent back.

## Shape

```
 Isla (Quickshell, QML)                    isla-files (Rust)
 ┌───────────────────────────┐  stdin    ┌──────────────────────────────┐
 │ files/Files.qml singleton │ ───────▶  │ main: line reader, dispatch  │
 │  (Process, request/reply, │  JSON     │ fs: list, watch, jobs, trash │
 │   events, shelf, places)  │  lines    │ thumbs, search, recents      │
 │ FilesView  (Super+E,      │ ◀───────  │ places (user dirs, udisks2)  │
 │  pick mode for any app)   │  stdout   │ openwith (desktop entries)   │
 │ QuickLook, Search, Shelf  │           │ print (IPP to CUPS)          │
 │ PickerTray (WhatsApp)     │           │ scan (eSCL to the scanner)   │
 │ PrintSheet, ScanView      │           │ bus: FileManager1, portal    │
 └───────────────────────────┘           └──────────────┬───────────────┘
                                    session D-Bus ◀─────┘ (other apps)
```

- Transport: JSON lines over the child's stdio (`PROTOCOL.md`). Files.qml
  starts the core with the shell (it owns D-Bus names other apps call) and
  keeps it for the session; it restarts it if it exits. Apps the core opens
  run in their own `systemd-run --user --scope`, so restarting the island
  (and with it the core) never takes them down.
- The binary reaches the island through the `quickshell` unit's PATH
  (`isla-files`); `ISLA_FILES_BIN` overrides it for development. When it is
  missing, WhatsApp and Slack fall back to Qt's dialog through the portal.

## Decisions

- **Browse** is mock concept 5 (Desk): a full window in the pill, 1040x680
  on a 1440p monitor, scaled by `height / 1440` (never below 0.85). Places,
  path bar, list and grid, sorting, multi-select (rubber band on empty
  space, Ctrl/Shift to add, autoscroll at the edges), context menu,
  keyboard navigation, the mouse's Back/Forward buttons, drag to move onto
  folders and places (Shift copies).
- **Quick Look** (Space) is one component for browse, search and pick:
  images and video (decoded by the sandboxed `isla-wallpaper-player`
  through Isla.Viewer's `ViewImage` and `ViewVideo`, so the island never
  parses them; Drive files are copied into memory first), PDF
  (`QtQuick.Pdf`, ships with QtWebEngine, still in the island), text and
  code (`readText` from the core). Audio has no preview yet.
- **Search** is concept 2 (Find): typing anywhere in Files opens it.
  Filename search walks from the chosen root with `ignore` (gitignore and
  hidden rules) and streams scored hits; content search uses the ripgrep
  libraries (`grep-searcher`, `grep-regex`). `/` or `~` switches to path
  mode with completion. Empty query shows recents (`recently-used.xbel`).
- **Shelf** is concept 6: files collected from anywhere (Ctrl+D, drag onto
  the shelf button, context menu), persisted by the core in
  `$XDG_STATE_HOME/isla/shelf.json`; move or copy them all into the current
  folder, put them on the clipboard as a file list, print them, clear.
- **Pick in WhatsApp** is concept 4 (Tray), with the second body: a rounded
  black panel under the WhatsApp pill joined by a neck, part of the same
  layer surface (the input mask covers both shapes, the focus grab is the
  same window). The page's `FileDialogRequest` stays pending while the tray
  is up; Attach answers it with the picked paths in selection order, Esc
  rejects it. The panel never tucks away. Accepted types filter the files
  (MIME globs and extensions); shelf items come first; numbered selection;
  big thumbnails for media; Space previews; folders navigate in place.
  WhatsApp's and Slack's saves and folder uploads use the Desk picker
  below; their GTK dialog stays only when the core is unavailable.
- **Pick for any app**: the Desk in pick mode, on the focused monitor.
  The core is the xdg-desktop-portal FileChooser backend (`isla.portal`,
  preferred for FileChooser only under Hyprland), so Chrome, GTK and Qt
  apps get it with no flag (Chrome uses the portal whenever it exists).
  A bar at the bottom holds the title, the save name (basename selected,
  typing goes there), the filter chip (globs case-insensitive, MIME types
  with `type/*`; folders always show), New folder, Cancel and the accept
  button. Open: one or many files, or folders; save: Replace confirmation
  when the name exists; SaveFiles: a folder, names made unique. Places,
  search, Quick Look stay; trash, rename, cut, print, scan, drag and the
  shelf are off. Closing the view cancels; one pick at a time, the rest
  queue. The portal's choices (extra combo boxes) are not shown.
- **File manager**: the core owns `org.freedesktop.FileManager1` (Chrome's
  "Show in folder", other apps' "Open containing folder"): folders open,
  items open selected, properties open the sheet. `isla-files.desktop`
  (`isla-files open %U`, which calls the same interface) is the default
  for `inode/directory`, so `xdg-open DIR` lands in Files. Both D-Bus names
  have activation files running `isla-files wake`, which asks the island
  to start the core and waits for the name.
- **Print** speaks IPP to the local CUPS (`localhost:631`) from Rust with a
  small IPP codec: printers, their attributes (copies, color modes, sides,
  media, quality, page ranges), Print-Job with the file (PDF, JPEG, PNG and
  text go as is; other images convert to PNG natively; office documents
  convert with `soffice --headless` when it is installed), job state polled
  until it ends, cancel, `job-hold-until` for held jobs.
- **Scan** speaks eSCL (AirScan) to the scanner directly from Rust over
  HTTP. Scanners are found with `avahi-browse` (`_uscan._tcp`), which the
  desktop already runs. This needs no SANE, no `scanner`/`lp` group, no
  `switch` and no reboot, and the HP only offers eSCL on the network anyway,
  so `sane-airscan` would be the same protocol behind another daemon.
  Preview is a 75 dpi color scan; a scan session collects pages and writes
  one PDF (JPEG pages embedded with DCTDecode by the core) or one image per
  page.
- **Thumbnails** follow the freedesktop spec in `$XDG_CACHE_HOME/thumbnails`
  (`large` 256 px, `x-large` 512 px; PNG with `Thumb::URI`/`Thumb::MTime`),
  so Nautilus and Isla share them. Images natively (`image` crate), video
  through `ffmpeg`, PDF through `pdftoppm`, both sandboxed (PROTOCOL.md,
  "Thumbnails"); failures go to `fail/isla-files`.
- **Trash** follows the freedesktop trash spec: home trash for the home
  file system, `$topdir/.Trash/$uid` (sticky, not a symlink) or
  `$topdir/.Trash-$uid` elsewhere. Restore, delete forever, empty.
- **Copy/move** run as jobs with byte progress, cancel, and conflicts that
  ask (replace, skip, keep both; once or for all). Moves rename within a
  file system and copy then delete across them. Keep-both names follow
  Nautilus: `name (2).ext`.
- **Archives**: extract and compress are jobs like copy. Both go through
  libarchive (BSD, reads RAR4/RAR5 and 7z, which no free Rust crate does
  fully) with a few dozen `extern "C"` calls instead of `compress-tools`,
  whose iterator drops symlink targets and the encryption flag and copies
  every chunk. Entries land in a hidden staging folder in the destination
  (paths checked, symlinks never followed) and move into place with the
  copy/move conflict machinery; "Extract here" is smart like Nautilus (one
  top-level item goes in as is, several get a folder). Writing zip and
  tar.gz through the same library adds no crate.
- **Drives**: udisks2 over D-Bus (zbus) for removable block devices (mount,
  unmount, eject) plus `/proc/self/mountinfo` for other user mounts; a
  change of either emits `placesChanged`.
- **Bookmarks**: the sidebar's extra folders are the GTK ones
  (`gtk-3.0/bookmarks`), so Nautilus, GTK file dialogs and Isla share
  them. The core edits the file the way GLib saves it and watches its
  directory (and a symlinked file's target's), so a change from any app
  emits `placesChanged` too.
- **Open with**: desktop entries from `XDG_DATA_DIRS`/`XDG_DATA_HOME`,
  `mimeapps.list` defaults and associations, `mimeinfo.cache`.

## System changes

- `quickshell` is built with `qt6.qtmultimedia` (Quick Look video/audio).
- The `quickshell` unit's PATH gains `isla-files`; the package wraps the
  core with `ffmpeg-headless`, `poppler-utils`, `bubblewrap`,
  `wl-clipboard` and `avahi` and links libarchive.
- Super+E opens Files. Under Hyprland, Files is the folder handler
  (`xdg.mimeApps`), and `xdg.portal` adds the package and prefers `isla`
  for FileChooser (x-d-p reads both at start: relogin or restart
  `xdg-desktop-portal` after a switch). Nautilus and Sushi are gone
  under Hyprland (Quick Look covers Sushi); GNOME keeps its own.
- No NixOS change for scanning (eSCL is direct); printing is already on.

## Plan

1. Contract: this file, `PROTOCOL.md`, crate skeleton (`main.rs`
   dispatch, `proto.rs`, `entry.rs`), `files/Files.qml` client.
2. Core in parallel: fs (list, watch, jobs, trash, places, open with,
   recents, shelf, clipboard); media (thumbnails, search, readText);
   devices (print, scan). `cargo test` covers trash, conflict names,
   search scoring, IPP encoding, eSCL parsing, the PDF writer.
3. QML in parallel: the Desk (browse, search, shelf, menus, properties);
   Quick Look, the WhatsApp tray, print and scan sheets.
4. Nix: package, unit PATH, qtmultimedia, Super+E.
5. Live test on both monitors, then commit.
