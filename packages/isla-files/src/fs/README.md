# File system

Local files: listing and sorting folders, places, trash, recents, the shelf, watching for changes and opening files.

`mod.rs` routes the commands. Anything that may take long goes through `jobs/`. `sys.rs` holds the helpers the other files share.

<!-- pages:start -->

## Modules

- [`jobs/`](jobs/README.md): Long file operations, one thread each, with progress, cancel and conflicts that wait for an answer.

## Small folders

- `list/`: Browsing: `list`, `stat`, `du`, `complete`.
- `openwith/`: Open with: desktop entries, `mimeapps.list` defaults and associations, `mimeinfo.cache`, Exec field codes, and launching apps in their own systemd scope so they outlive the island.
- `order/`: Listing order (PROTOCOL.md, "Order"): sorts Entries and keeps listings' keys for `sort`.
- `places/`: The sidebar: home, recent, XDG user directories, GTK bookmarks, removable drives (udisks2 over D-Bus), other user mounts (mountinfo), Google Drive accounts (drive/) and the trash.
- `recents/`: Recent files from `$XDG_DATA_HOME/recently-used.xbel` (the file GTK apps share), and recording the files the island opens in it.
- `sys/`: Reads the mounts from `/proc/self/mountinfo`.
- `trash/`: The freedesktop Trash specification 1.0: the home trash for files on its own file system, `$topdir/.Trash/$uid` or `$topdir/.Trash-$uid` on other mounts.
- `watch/`: Change events: `dirChanged` for the watched directories and the trash (inotify, straight through libc so no `notify` backend feature is needed), `placesChanged` when mounts, udisks2 drives or the GTK bookmarks change, `driveBackupsChanged` when Drive's backups config or a run's state file changes.

## Files

- `args.rs`: Argument helpers shared by the command handlers: absolute paths, sort specs, job replies.
- `clip.rs`: The Wayland clipboard through `wl-copy`: file lists as `text/uri-list`, plain text as is.
- `edit.rs`: Renaming and creating files and folders.
- `mod.rs`: Browsing and file operations.
- `names.rs`: Free names for new files: Nautilus-style "keep both" copies (`name (2).ext`) and numbered new items (`name 2`).
- `open_cmds.rs`: Opening commands: apps, the clipboard, mounts, bookmarks and the shelf.
- `operate.rs`: Operation commands: copy, move, archives, trash, delete and job control.
- `shelf.rs`: The shelf: files collected from anywhere, kept in `$XDG_STATE_HOME/isla/shelf.json` across restarts.
- `sys.rs`: Small system helpers shared by the fs modules: XDG base directories, statvfs, access(2), /proc/self/mountinfo and readable io errors.

<!-- pages:end -->
