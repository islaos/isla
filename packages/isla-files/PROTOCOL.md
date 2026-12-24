# isla-files protocol

JSON lines over stdio. The island writes one request per line to the core's
stdin; the core writes replies and events, one per line, to stdout. Logs go
to stderr. Paths are absolute, UTF-8 (non UTF-8 names are skipped).
Timestamps are Unix seconds. Sizes are bytes.

```
request  {"id": 7, "cmd": "list", "path": "/home/u"}
reply    {"id": 7, "ok": true, "result": {...}}
error    {"id": 7, "ok": false, "error": "No such file or directory"}
event    {"event": "dirChanged", "path": "/home/u"}
```

A reply may come in parts: `{"id": 7, "part": [...]}` lines ahead of
it, which carry the first items of one of its lists (see Parts).

Replies can arrive in any order. Work that takes time (copy, search,
thumbnails, print, scan) replies at once with an id and reports through
events.

At start the core emits `{"event": "ready", "version": "0.1.0", "home": "/home/u"}`.

## Entry

Every file the core reports has this shape:

```
{"name": "a.png", "path": "/home/u/a.png", "parent": "/home/u",
 "dir": false, "size": 1234, "mtime": 1700000000, "kind": "image",
 "mime": "image/png", "hidden": false, "link": false,
 "items": -1, "thumb": ""}
```

- `kind`: `folder image video audio pdf text code archive document
  spreadsheet presentation font executable other`.
- `items`: entry count of a directory (capped at 9999), -1 for files.
- `thumb`: a valid cached freedesktop thumbnail path, or "" (ask `thumbs`).

Some commands add fields (noted below).

## Browsing

| cmd | args | result |
|---|---|---|
| `places` | | `{"places": [Place], "trashCount": n}` |
| `list` | `path`, `hidden` (bool), `sort` (optional, see Order), `keep` (bool), `replaces` (listing id), `page` (optional, entries per line, see Parts) | `{"path", "entries": [Entry], "free", "total", "writable"}`; with `sort`, `entries` in that order, and with `keep` also `listing` (id for `sort`) |
| `sort` | `listing`, `sort` | `{"order": [i]}`: indices into that `list` reply's `entries`, in the new order; an error once the listing is no longer kept |
| `watch` | `paths` ([string]) | `{}`; replaces the watched set |
| `stat` | `path` | Entry plus `mode` ("rwxr-xr-x"), `owner`, `group`, `atime`, `ctime` (change), `btime` (birth or 0), `target` (symlink target or "") |
| `du` | `path` | `{"size", "files", "dirs"}` (recursive, may take a while) |
| `readText` | `path`, `max` (bytes, default 65536) | `{"text", "truncated", "binary"}` |
| `complete` | `prefix` ("~/Doc", "/us") | `{"dir", "matches": [Entry]}` directories first, at most 50 |

`list` paths: an absolute directory, `recent:` (recent files, newest
first, adds `used`), or `trash:` (adds `origin`, the original path, and
`deleted`; `path` is the item inside the trash `files/` directory).

Place: `{"name", "path", "icon", "kind", "device", "removable", "mounted",
"canEject", "free", "total"}`; `kind` is `home recent user bookmark trash
drive mount cloud`; `icon` is one of `home recent desktop documents
downloads music pictures screenshots videos public templates folder trash
usb drive network cloud`. Unmounted drives have `path` "" and `mounted`
false. `cloud` is a Google Drive account (see Google Drive).

Bookmarks are the GTK ones, `$XDG_CONFIG_HOME/gtk-3.0/bookmarks` (shared
with Nautilus and GTK file dialogs), one `file://URI [label]` per line.
They follow the user directories, in the file's order, as kind `bookmark`
with icon `folder`, named by their label or else the folder's name, with
the path normalised (no trailing slash). Other schemes, malformed lines,
missing folders and paths already shown (home, a user directory, a drive
or a mount) are left out.

Events: `dirChanged {path}` (debounced 150 ms, for watched paths, also
`trash:` when the trash changes), `placesChanged {}` (also when the
bookmarks file changes, its `gtk-3.0` directory is created, moved or
swapped, or, for a symlinked file, its target changes).

## Order

`sort` is `{"key", "desc", "folders"}`: `key` `name` (default),
`modified`, `size` (folders by `items`), `kind` or `newest`; `desc`
(bool, default false); `folders` `first` (default) or `last`, which holds
in either direction. Time is `deleted` in the trash, `used` for recent
files, else `mtime`. Ties on the key go by name, and `desc` reverses
both. `newest` is the picker tray's: each side newest first, then by
name, `desc` ignored.

Names compare naturally, a total order sorted stably: lower-cased, cut
into ASCII digit runs and the rest, compared run by run. Two numbers
compare by value (exactly, at any length); two text runs by the
collation of the first of `LC_ALL`, `LC_COLLATE`, `LANG` that is set
(UTF-16 code units for `C`, `POSIX` or none), as Qt's `localeCompare`;
a text run sits below every number when it collates before "0" (space,
punctuation) and above every number otherwise, so non-ASCII digits
(`٣`, `３`) are text. Then fewer runs first, then fewer leading zeros in
the first numbers that differ in them (`file 1`, `file 01`), then the
names' UTF-16 code units, so distinct names never tie.

With `keep`, the core keeps a sorted listing's sort keys, so `sort`
reorders it without reading the disk again: up to 8 listings, the least
recently listed or sorted dropped first, and `replaces`, the requester's
previous listing, dropped at once. A listing id is a string unique
across the core's restarts (its start time and pid, then a count), so an
id from an earlier core names nothing.

## Parts

With `page` (above 0), `list` sends its `entries` `page` per line, so a
big folder never comes as one line the island must parse at once: whole
pages of the first entries as `{"id", "part": [Entry]}` lines, in order,
ahead of the reply, whose `entries` holds the last `page` or fewer. The
listing is the parts' entries followed by the reply's, and `sort`
indices count over all of them. An error reply sends no parts. Without
`page` (or 0) the reply is whole.

## Operations

| cmd | args | result |
|---|---|---|
| `copy` | `sources`, `dest` (dir), `conflict` (`ask` default, `replace`, `skip`, `rename`) | `{"job"}` |
| `move` | same as copy | `{"job"}` |
| `trash` | `paths` | `{"job"}` |
| `delete` | `paths` (forever; also items under `trash:`) | `{"job"}` |
| `restore` | `paths` (items in the trash `files/` directory) | `{"job"}` |
| `emptyTrash` | | `{"job"}` |
| `rename` | `path`, `name` | `{"path"}` (error if the name exists) |
| `mkdir` | `dir`, `name` | `{"path"}` (adds " 2", " 3" if taken) |
| `newFile` | `dir`, `name` | `{"path"}` (empty file, same naming) |
| `extract` | `paths` (archives), `dest` (dir; default each archive's folder), `mode` (`smart` default, `folder`), `conflict` | `{"job"}` (see Archives) |
| `compress` | `paths`, `dest` (dir; default the first path's folder), `name` (default the single item's name, else "Archive"), `format` (`zip` default, `tar.gz`), `conflict` | `{"job"}` (see Archives) |
| `cancel` | `job` | `{}` |
| `resolve` | `job`, `action` (`replace` `skip` `rename` `cancel`), `all` (bool) | `{}` |

Job events:

```
{"event": "job", "job": 3, "kind": "copy", "state": "running",
 "bytes": 1000, "totalBytes": 9000, "files": 1, "totalFiles": 4,
 "current": "/src/b.png", "error": ""}
```

`kind` is the command: `copy`, `move`, `trash`, `delete`, `restore`,
`emptyTrash`, `extract`, `compress`. `state`: `running`, `conflict`
(waiting for `resolve`), `done`, `failed`, `cancelled`. The last event of
a job is `done`, `failed` or `cancelled`; `done` adds `"results": [paths
created]`. A `conflict` event adds `"source": Entry, "target": Entry`.

## Archives

`extract` reads whatever libarchive does: zip, tar (plain, gz, xz, zst,
bz2, lz4, lzma), 7z, rar (4 and 5), iso, cpio, deb, and single compressed
files (`notes.txt.gz` gives `notes.txt`). Each archive unpacks into a
hidden `.isla-extract-*` folder inside its destination, then the
top-level items move into place like a `move` (same conflicts and
`resolve`); the staging folder is removed whatever happens. `smart` puts a
single top-level item straight into the destination and wraps several in
a folder named after the archive without its extensions
(`photos.tar.gz` -> `photos`); `folder` always makes that folder.
`results` are the created top-level paths. Progress `bytes`/`totalBytes`
are of the archive files read; `totalFiles` is only known at `done`.

Entries with absolute paths or `..` fail the job, as does writing through
a symlink an earlier entry made; links are made as links, never followed.
Modes are kept without setuid/setgid/sticky (the owner always keeps read,
and rwx on folders). Devices, pipes and sockets are skipped.
Password-protected archives fail with "... is password-protected; encrypted
archives are not supported".

`compress` writes `<name>.zip` (deflate) or `<name>.tar.gz` (pax) with
folders, symlinks as symlinks, modes and mtimes, to a hidden temp file in
`dest` that takes its name at the end. An existing target is a conflict
(`source` is the new archive): `rename` gives `name (2).zip`.

## Thumbnails

| cmd | args | result |
|---|---|---|
| `thumbs` | `paths`, `size` (`large` 256 default, `x-large` 512) | `{}` |

Each path then gets `{"event": "thumb", "path", "size", "thumb"}` with the
PNG path, or `"thumb": ""` if none can be made (SVG included: QML draws SVG
itself). Requests are queued; asking again for a queued path does not
duplicate work. At most 256 wait: past that the oldest are dropped, each
with `{"event": "thumb", "path", "size", "thumb": "", "dropped": true}`,
which settles nothing (ask again to get it).

The tools that parse a file for its thumbnail (`ffmpeg`, `ffprobe`,
`pdftoppm`, and the image decoder, `isla-files image-thumb PX`, this binary
again, which decodes png, jpeg, webp, gif and the rest of the `image` crate's
formats and prints a scaled PNG) never run as the user does. Each runs in bubblewrap, the video
wallpaper player's profile (`--unshare-all --die-with-parent --new-session
--cap-drop ALL --clearenv`, only `/nix/store`, a private `/dev` and `/proc`,
and for `pdftoppm` the system's `/etc/fonts` from the store): no home, no
`/run/user`, no `/tmp`, no network, Wayland or D-Bus. With a systemd user
manager, bubblewrap starts in the player's scope (`systemd-run --user
--scope --expand-environment=no -p MemoryMax=1G -p MemorySwapMax=0 -p
CPUQuota=200% -p TasksMax=64`; the flag keeps systemd-run from filling
`$VAR` in the tool's arguments), so the tool's memory and tasks never
count against the island; the probe, its 1 to 15 minute backoff and the
fallback (bubblewrap alone, logged, in an isla-sandbox or without a user
manager; the jail's 3 GiB address space cap is then the only memory cap,
charged to the island) are the player's (`src/thumbs/sandbox/scope.rs`).
The file is opened by the core
(symlinks resolved, then the name checked with `fstatat(AT_SYMLINK_NOFOLLOW)`
as a regular file, opened with `O_NOFOLLOW` and compared by device and
inode) and inherited read only on fd 3; ffmpeg reads it with
`-protocol_whitelist fd` and a demuxer and decoder allowlist per use
(`src/thumbs/tools.rs`). The output comes back through a pipe on fd 5,
capped at 16 MiB, and is decoded only within the bucket's size. A file's
runs (ffprobe, then ffmpeg) share one 15 s budget, and none starts with
less than 2 s of it left: a budget spent by a tool that ran is the file's
doing, a fail marker, so a hostile file never runs again on every visit.
The jail also refuses to run without a user namespace of its own (a
setuid bubblewrap leaves the host's identity `uid_map`, where
`RLIMIT_NPROC` would count all of the user's tasks).

Inside, `isla-files jail` (this binary, bound at `/jail`) runs first, as
the player does in its own `main`: Landlock (ABI 3 or newer; no writes but
to device nodes, so fd 3 cannot be reopened writable through
`/proc/self/fd`; no exec but of the tool and its ELF interpreter, which
can still map another program itself, in the same jail; ABI 6 also scopes
abstract sockets and signals), limits (30 s of processor time, 1 GiB of
data, 3 GiB of address space, shared mappings included, 64 tasks, no
real-time priority, no file writes, no core), and the player's seccomp
denylist plus System V shared memory, `chmod`, `chown`, `utimes`, xattr
removal and the inode flag and fs-verity ioctls (a read only fd still lets
its owner change those). `execve` is denied; `execveat` passes only with
the jail's tool fd and `AT_EMPTY_PATH`, which the jail's own exec uses
(an absolute path ignores the fd, so Landlock is what limits the
program). Then it writes `J` on fd 4 (close on exec) and execs the tool.
The core uses a tool's output only after that `J`: without bubblewrap,
user namespaces or Landlock there is no thumbnail and no fail marker,
never an unsandboxed run. Tools are taken from `PATH` only where they
resolve into the Nix store. The check `isla-files-sandbox` runs hostile
stubs through all of it (`src/thumbs/sandbox/tests.rs`).

## Search, recents

| cmd | args | result |
|---|---|---|
| `search` | `query`, `root` (default home), `content` (bool), `hidden` (bool), `limit` (default 200) | `{"search"}` |
| `cancelSearch` | `search` | `{}` |
| `recents` | `limit` (default 50), `sort` (optional, see Order) | `{"entries": [Entry + used]}` |

Search events, batched every ~60 ms:

```
{"event": "searchResults", "search": 2, "hits": [Hit], "done": false}
```

Hit: Entry plus `score` (higher is better), `ranges` ([[start, end)] in
Unicode code points, end exclusive, of the match in `name`), and for
content hits `line` (text of the line, trimmed to 160 chars) and `lineNo`.
Content hits (one per file, its first matching line) come after name hits
and score lower. Hits are sorted within a batch only, so the UI sorts the
whole list. The walk stops at `limit` in walk order. The final event has
`done: true`.

## Opening

| cmd | args | result |
|---|---|---|
| `apps` | `path` | `{"mime", "apps": [{"id", "name", "icon", "default"}]}` |
| `open` | `paths`, `app` (desktop id, optional: the default app) | `{}` |
| `clipboard` | `paths`, `cut` (bool) | `{}` (text/uri-list on the Wayland clipboard) |
| `copyText` | `text` | `{}` |
| `mount` | `device` | `{"path"}` |
| `unmount` | `device`, `eject` (bool) | `{}` |
| `addBookmark` | `path` | `{}`; appends `file://URI` to the bookmarks, unless already there |
| `removeBookmark` | `path` | `{}`; drops its lines, keeping every other line as it was |

Bookmark edits work like GLib's saves: the file is replaced atomically
and keeps its permissions; a symlinked file is written through; a file
this user may not write fails with an error rather than being replaced;
a new file gets `0666` less the umask in a `0700` `gtk-3.0`. They emit
`placesChanged`.

## Desktop integration

With `ISLA_FILES_NO_BUS` set (the island sets it when Nix turns the Files
app off) the core takes no name. Otherwise:

After `ready` the core takes two names on the session bus (taking them
over from an owner that allows it, else queueing):

- `org.freedesktop.FileManager1` at `/org/freedesktop/FileManager1`.
  `ShowFolders`, `ShowItems` and `ShowItemProperties` emit
  `{"event": "show", "how": "folders" | "items" | "properties", "paths": [...]}`
  with `file://` URIs decoded to paths (`trash:///` becomes `trash:`,
  `recent:///` `recent:`; other schemes are dropped). `folders` opens
  Files at `paths[0]` (just opens Files when empty); `items` opens the
  parent of `paths[0]` with the items selected; `properties` also shows
  the properties of `paths[0]`.
- `org.freedesktop.impl.portal.desktop.isla` at
  `/org/freedesktop/portal/desktop`, the xdg-desktop-portal FileChooser
  backend (`OpenFile`, `SaveFile`, `SaveFiles`). Each call emits

```
{"event": "pick", "pick": 7, "mode": "open" | "save" | "saveFiles",
 "title": "Save File", "acceptLabel": "", "appId": "google-chrome",
 "multiple": false, "directory": false,
 "filters": [{"name": "Images", "globs": ["*.png"], "mimes": ["image/*"]}],
 "filter": 0, "folder": "/home/u/Downloads", "name": "report.pdf",
 "files": ["a.txt"]}
```

  and waits for the island's answer. `filter` is the index of the
  current filter (the first when the app named none, a current filter
  outside the app's list is added to it), or -1 when there are no
  filters; `folder` and `name` are "" when the app gave none
  (a SaveFile `current_file` sets both); `files` are the names a
  SaveFiles saves. Choices are not shown; their defaults go back. When
  the app closes the request (`org.freedesktop.impl.portal.Request.Close`
  on the handle) the core answers it and emits `{"event": "pickClosed", "pick": 7}`.

| cmd | args | result |
|---|---|---|
| `pickAnswer` | `pick`, `paths` (null: cancelled), `filter` (index or -1) | `{}` |

`paths` are absolute: the chosen files (or folders for `directory`) for
open, the target file for save, the chosen folder for saveFiles (the core
answers with each name in it, made unique like keep-both copies).

Command lines: `isla-files open [PATH|URI...]` (the desktop entry for
folders) calls `ShowFolders` for folders and `ShowItems` for files;
`isla-files wake NAME` (the D-Bus activation files) runs
`qs ipc call isla startFiles` (`-c isla` unless `QS_CONFIG_PATH` or
`QS_CONFIG_NAME` is set; `ISLA_QS`, a command line such as
`quickshell -p DIR`, replaces `qs -c isla`) and waits up to 20 s for NAME
to appear.

## Shelf

| cmd | args | result |
|---|---|---|
| `shelf` | | `{"items": [Entry + from]}` |
| `shelfAdd` | `paths` | same |
| `shelfRemove` | `paths` | same |
| `shelfClear` | | same |

`from` is the parent directory, home shortened to `~`. Missing files are
dropped. Every change emits `{"event": "shelfChanged", "items": [...]}`.

## Print

| cmd | args | result |
|---|---|---|
| `printers` | | `{"printers": [{"name", "info", "model", "state", "reasons", "default", "accepting"}]}` |
| `printerOptions` | `printer` | `{"copies": [1, 99], "colors": ["color", "monochrome"], "sides": [...], "media": [...], "mediaDefault", "qualities": [...], "pageRanges": bool, "formats": [...]}` |
| `print` | `printer`, `path`, `copies`, `pages` ("1-3,5" or ""), `color`, `sides`, `media`, `quality`, `hold` (bool) | `{"job"}` (CUPS job id) |
| `printJobs` | `printer` | `{"jobs": [PrintJob]}` |
| `cancelPrint` | `job` | `{}` |

`state` of a printer: `idle`, `processing`, `stopped`. PrintJob:
`{"job", "name", "state", "reasons", "printer"}` with `state` one of
`pending held processing stopped canceled aborted completed`. After
`print` the core polls the job and emits `{"event": "printJob", ...PrintJob}`
on every change until it ends.

## Scan

| cmd | args | result |
|---|---|---|
| `scanners` | | `{"scanners": [{"name", "url", "model"}]}` (`url` is the eSCL root, e.g. `http://192.168.1.6:8080/eSCL`) |
| `scannerCaps` | `url` | `{"model", "sources": ["platen"], "colors": ["color", "gray", "bw"], "resolutions": [75, 150, 300, 600], "formats": ["image/jpeg", "application/pdf"], "maxWidth", "maxHeight"}` (300 dpi units, as eSCL) |
| `scannerStatus` | `url` | `{"state": "Idle" or "Processing", "adf": ""}` |
| `scan` | `url`, `preview` (bool), `resolution`, `color`, `session` (id or 0 for a new one) | `{"session", "job"}` |
| `scanFinish` | `session`, `dir`, `name`, `format` (`pdf`, `jpeg`, `png`) | `{"paths"}` |
| `scanDiscard` | `session` | `{}` |

Scan events: `{"event": "scanJob", "job", "session", "state", "page", "image", "error"}`
with `state` `scanning`, `done` (`image` is the page JPEG in the cache),
`failed`. A preview scan is a 75 dpi page in its own session that is not
kept.

## Google Drive

Design and states: `docs/drive/README.md`. Accounts are the rclone remotes
of type `drive` (`rclone listremotes --long`, listed again only after a
connect, a rename or a cancel, or when the file `rclone config file`
names changes); `ISLA_RCLONE` replaces the `rclone` binary. A Drive path
is `drive:<remote>` (the account's root) or `drive:<remote>/<path>`, with
`/` separators and no trailing slash.

**Places.** Each account adds a Place with `kind` `cloud`, `icon` `cloud`,
`path` `drive:<remote>`, `name` its label, `device` the remote,
`mounted` true, `removable` and `canEject` false, plus `used` (bytes in
Drive), `other` (Gmail and Photos), `free`, `total` and `state`: `ok`,
`signedOut`, `offline` or `unknown` (not asked yet). `places` answers
from a cache and never waits for the network: an account's numbers are
asked (`rclone about --json`) at start, when they are older than 10
minutes, and after a run, a copy or a connect, each answer emitting
`placesChanged`.

**Listing.** `list` on a Drive path runs `rclone lsjson` (one level) and
answers `{"path", "entries", "free", "total", "writable": true, "drive":
{"remote", "label"}}`. Entries keep the Entry shape with Drive paths in
`path` and `parent`, `mtime` from `ModTime`, `size` 0 for Google's own
documents (lsjson's -1), `kind` and `mime` from the MIME type and name,
`items` -1 and `thumb` "". A folder that is a backup's destination adds
`"backup": {"id", "source", "mode"}`; the `Older versions` folder beside
destinations adds `"olderVersions": true`. Sorting, `keep` and `page` work
as for local folders. Failures answer `ok: false` with `error`
`"drive:signedOut"`, `"drive:offline"` or rclone's message. `watch`
ignores Drive paths; `stat`, `du`, `thumbs`, `open`, `copy`, `move`,
`trash`, `rename` refuse them. `readText` on a Drive file reads its first
`max` bytes with `rclone cat --count` and answers as for a local file.

**Listing cache.** A Drive listing costs about 1.4 s (an rclone start and
a Drive API call), so the core keeps the listings it has read, in memory
and in `$XDG_CACHE_HOME/isla/drive/lists-<remote>.json` (mode 0600, the
2000 folders used last, written at most every 5 s), across restarts.
`list` on a Drive folder it has answers at once from that copy, with
`"cached": <unix time it was read>`, and reads it again in the
background; when the new listing differs it emits `{"event":
"dirChanged", "path"}` for that folder (the island lists it again and
gets the fresh copy, with `"cached"` of now). Without a copy `list` waits
for rclone as before. These background reads run two at a time: a
folder's refresh goes before the reads ahead and runs once however often
the folder is listed meanwhile. After every Drive listing the core reads
ahead the subfolders it lists that it has no copy of younger than 10
minutes, so opening one is instant; a refresh that ends after the user
listed another folder reads nothing ahead. A refresh that
fails leaves the copy in place and emits nothing. `driveMkdir`, a
`driveCopy` that ends and a backup run that ends drop the copies of the
folders they wrote to (and their parents), and listings of a remote that
is signed out are kept; a remote that is no longer an account loses its
file.

**Previews.** Quick Look reads Drive files without saving them:
`driveUrl` answers a URL of the file on a local read only HTTP server,
`rclone serve http <remote>: --addr 127.0.0.1:0 --read-only
--vfs-cache-mode off` with `RCLONE_BASEURL=/<token>` in its environment,
one per account, started on the first `driveUrl` for it and stopped after
10 minutes without one and without a client connected (an ESTABLISHED
connection on its port in `/proc/net/tcp`, such as a video playing or
paused), or with the core (it dies with its parent). `<token>` is 32
random hex digits, new for each server; it is never on a command line
(`ps` shows every user's) nor in a log, only in the environment, which
only the same user can read, so other users on the machine cannot find
a URL, and anything outside `/<token>/` answers 404. The port is read from
rclone's "HTTP Server started on [...]" line. The server answers byte
ranges, so images load and videos and audio seek as they stream. PDFs,
which Qt's viewer opens only from a file, go through `driveFetch`: the
file is copied into `$XDG_RUNTIME_DIR/isla/drive-preview/` (memory, gone
at logout) with `rclone copyto --max-transfer 64Mi --cutoff-mode hard`,
so no copy passes 64 MiB even when Drive does not say a size (Google's
documents), at most 256 MiB in all (the oldest go first), and emptied
when the core starts. A file whose folder listing is not kept is first
read with `rclone lsjson --stat`, which refuses a folder or a size past
64 MiB before copying. Copies of different files run at once; a second
`driveFetch` of a file being copied waits for that copy.

| cmd | args | result |
|---|---|---|
| `driveUrl` | `path` (Drive file) | `{"url"}`; `http://127.0.0.1:<port>/<token>/<path, percent-encoded per segment>` |
| `driveFetch` | `path` (Drive file) | `{"path"}`: the local copy; `error` `"drive:tooBig"` past 64 MiB (known before, or rclone stopped at it with exit 8) |
| `driveMkdir` | `dir` (Drive path), `name` | `{"path"}`; refuses a `dir` that is or sits inside `Backup/Packed` |
| `driveCopy` | `sources` (local paths), `dest` (Drive path) | `{"job"}`; `rclone copy`, kind `driveCopy`; refuses a `dest` that is or sits inside `Backup/Packed` |
| `driveConnect` | `label` | `{"remote"}`; sign in starts in the browser |
| `driveReconnect` | `remote` | `{}`; sign in starts in the browser |
| `driveConnectCancel` | `remote` | `{}` once that sign in ended and its last `driveConnect` event went out (at most 5 s) |
| `driveRename` | `remote`, `label` | `{}`; emits `placesChanged` |
| `driveBackups` | | `{"backups": [Backup]}` |
| `driveBackupSave` | `backup` (Backup without `status`; no `id` creates one; `dest` "" or left out picks the default) | `{"backup"}` as saved |
| `driveBackupRemove` | `backup` (its id) | `{}` once its run ended (at most 5 s); nothing in Drive changes |
| `driveBackupPlan` | `backup` (an `id`, or a draft Backup) | `{"dest", "copy", "copyBytes", "delete", "unchanged", "deletes": [paths, first 20]}`; `dest` as it would be saved |
| `driveBackupRun` | `backup` (its id), `scheduled` (bool, default false) | `{}`; starts `isla-files drive run <id> --manual`, or without `--manual` (a scheduled run's guards) when `scheduled` |
| `driveBackupStop` | `backup` (its id) | `{}`; the run ends `idle` with reason `stopped` |

`driveCopy` job events are the usual `job` events (`bytes`,
`totalBytes`, `files`, `totalFiles`, `current`) from rclone's stats; a
`failed` one carries `error` `"drive:signedOut"`, `"drive:offline"`,
`"drive:uploadLimit"` or rclone's message.

`driveConnect` names a new remote `gdrive-<label in lower case, spaces as
->` (made unique with `-2`, `-3`), appends its section (`type = drive`,
`scope = drive`, and the `client_id` and `client_secret` of an existing
drive remote when one has them) to the file `rclone config file` names
(atomically, mode 0600, never on a command line), then signs in like
`driveReconnect`, which runs `rclone config reconnect <remote>:
--auto-confirm`; both open the browser and emit `{"event":
"driveConnect", "remote", "state": "waiting" | "done" | "failed" |
"cancelled", "error"}`, then `placesChanged` when done. A new account's
label is saved before sign in starts, and a cancelled one's section and
label are removed. A sign in that ends `done` sets every backup of the
account that `failed` with `signedOut` to `waiting` with reason "",
`message` "" and `retryAt` now, so the next `drive due` runs it as a
scheduled run; the island starts nothing itself.

**Backups.** Kept in `$XDG_CONFIG_HOME/isla/drive.json` (`{"accounts":
{remote: {"label"}}, "backups": [Backup]}`, written atomically):

```
{"id": "k3f9", "source": "/home/u/Documents", "remote": "gdrive-pessoal",
 "dest": "Backup/desk/Documents", "mode": "copy" | "mirror" | "packed",
 "daily": "03:00" | "", "created": 1700000000,
 "status": Status}
```

`daily` "" means only when asked. `dest` is a folder in `remote` (no `.`
or `..`), and `remote` one of the accounts. A saved `dest` never equals,
holds or sits inside another backup's `dest` on the same account or its
`Older versions` folder, nor sits inside its own `Older versions` (error
"Drive folder overlaps the backup of <source>"); the default,
`Backup/<hostname>/<folder name>`, takes " 2", " 3" to stay clear.
`status` comes from the run's state file,
`$XDG_STATE_HOME/isla/drive/<id>.json`:

```
{"state": "idle" | "running" | "waiting" | "done" | "failed",
 "reason": "" | "stopped" | "offline" | "uploadLimit" | "signedOut" |
           "tooManyDeletes" | "locked" | "error",
 "message": "", "manual": false, "started": 0, "finished": 0,
 "lastSuccess": 0, "retryAt": 0, "nextRun": 0, "wouldDelete": 0,
 "lastPrune": 0,
 "stats": {"bytes", "totalBytes", "files", "totalFiles", "speed", "eta",
           "transferring": [{"name", "size", "bytes", "speed"}]},
 "result": {"copied", "deleted", "bytes"}}
```

`nextRun` is the next scheduled time (0 when only when asked). `waiting`
with reason "" is a backup due to run again (after a sign in), with
`retryAt` the time it became due. Any change
to `drive.json` or a state file emits `{"event": "driveBackupsChanged"}`
(debounced 200 ms); the island asks `driveBackups` again.

Command lines: `isla-files drive run <id> [--manual]` runs one backup in
the foreground (one at a time per backup: a second run of the same id
exits at once; a backup removed while it runs writes no state at its
end); `isla-files drive due` runs, one after another, every backup whose
daily time passed since its last start, whose `retryAt` passed, or that
waits for the internet. Runs pass `--use-json-log --stats 1s
--stats-log-level NOTICE -v --drive-stop-on-upload-limit --backup-dir`,
and scheduled Mirror runs `--max-delete 50`. Every Mirror run, manual
too, first refuses a source that is not a folder with something in it
(`failed` `error`, "<source> is empty or missing, so nothing in Drive
was changed"), then does the dry run of `driveBackupPlan`: removals with
nothing copied and nothing unchanged end it `failed` `tooManyDeletes`,
as do over 50 removals in a scheduled run, with the count in
`wouldDelete` before anything in Drive changes; a failed dry run ends it
as that failure would. A stop (SIGTERM, SIGINT, also to the whole
process group) ends it `idle` `stopped`.

**Packed backups.** A third `mode`, `packed`, backs a folder up with
restic into one repository per account, `rclone:<remote>:Backup/Packed`
(shared by every packed backup and every machine of that account, so
identical data is stored once): many files go up as a few packs of about
16 MiB, so Google's limit of about two new files a second stops mattering.
In Drive the repository holds restic's own files, not the folder's. Every
restic call gets `RESTIC_REPOSITORY`, `RESTIC_PASSWORD_FILE` from
`ISLA_RESTIC_PASSWORD_FILE`, `-o rclone.program=<rclone>` and `-o
rclone.args="serve restic --stdio --drive-stop-on-upload-limit"`, and
`/run/wrappers/bin` ahead on `PATH` (fusermount3). `ISLA_RESTIC` replaces
the `restic` binary; `ISLA_RESTIC_LOCAL=<dir>` makes the repository the
local folder `<dir>/<remote>` instead (tests and the sandbox). Without
`ISLA_RESTIC_PASSWORD_FILE`, or with that file missing or empty,
`driveBackups` answers `"packed": false` beside `backups` and
`driveBackupSave` refuses `packed` ("Packed backups need a repository
password"). A packed Backup's `dest` is always `Backup/Packed`; it never
counts as overlapping another packed backup, while a copy or mirror
`dest` may not be or sit inside `Backup/Packed`, and a mirror's may not
hold it either (its sync would move the repository into `Older
versions`), whether or not this machine has a packed backup ("Drive
folder Backup/Packed holds the packed backups"; `driveMkdir` and
`driveCopy` refuse it with the same error). Its snapshots carry the tag
`isla-<id>` and `--host <hostname>`.

A packed run (`isla-files drive run`, same lock, state file and stop as
the others) refuses an empty or missing source like a Mirror, runs
`restic init` when `restic cat config` says the repository does not
exist (holding `$XDG_STATE_HOME/isla/drive/.packed-<remote>.lock` and
asking again under it, so two first runs on one account make one), then
`restic backup <source> --tag isla-<id> --host <hostname>
--json --exclude-caches`. Its `status` lines become `stats` (`bytes_done`,
`total_bytes`, `files_done`, `total_files`, `seconds_remaining` as `eta`,
`speed` from bytes over time, `current_files` as `transferring` with
`size` and `bytes` 0), its `summary` the `result` (`copied` =
`files_new` + `files_changed`, `deleted` 0, `bytes` = `data_added`).
After a run that ends `done`, when the state's `lastPrune` is over 7 days
old, it runs `restic forget --tag isla-<id> --host <hostname>
--keep-daily 7 --keep-weekly 4 --keep-monthly 12 --prune` and sets
`lastPrune`; a failed prune leaves the run `done`, `lastPrune` as it was
(tried again after the next run) and `message` "Old versions were not
removed (<why>); this is tried again after the next backup.". When
`backup` or `forget` finds the repository locked, the run runs `restic
unlock` once (it removes only stale locks: over 30 minutes old, or of a
process gone from this machine; never `--remove-all`) and tries once
more. Failures classify as for rclone, plus: a wrong password `failed`
`error` "The packed backup's password does not open its repository";
"repository is already locked" after that retry `waiting` reason
`locked`, retried by `due`.
`driveBackupPlan` on a packed backup runs `restic backup --dry-run --json`
and answers `copy` (`files_new` + `files_changed`), `copyBytes`
(`data_added`), `delete` 0, `unchanged` (`files_unmodified`), `deletes`
[], `dest`.

Packed backups are browsed through `restic mount`:

| cmd | args | result |
|---|---|---|
| `drivePackedMount` | `remote` | `{"path"}`: the mount point, `$XDG_RUNTIME_DIR/isla/packed/<remote>` |

The first call for an account starts `restic mount <path>` (its
`snapshots`, `tags`, `hosts`, `ids` folders; under `tags/isla-<id>/` one
folder per snapshot, named by its time, and `latest`) and waits up to 20 s
for "Now serving the repository"; later calls answer at once. The island
calls it as a Desk starts showing a path under the mount (and before
reloading one), then every 60 s while it shows it. A `copy` or `move`
with sources under a mount holds it while it runs, and its end counts as
a call. 10 minutes after the last call the core unmounts it with
`fusermount3 -u` and stops restic (SIGINT); when that unmount answers
busy (a file in it is open, in a player say) the mount stays and counts
as called then. At start it unmounts what an earlier core left there
(`fusermount3 -u -z`). Files under a mount point are local paths for
every other command: `list`, `stat`, `readText`, Quick Look and `copy` to
a local folder (that is how a packed backup is restored) work as on any
read only folder, except that `copy` takes a symlink in the listings
above the versions' contents (`<remote>/tags/isla-<id>/latest`, at most
four levels under the mounts) as the version folder it names, copied
under its own name; `thumbs` refuses them (a thumbnail would read the
file over the network), and the island asks for none there. In a Drive listing, the folder that is an account's
repository (`Backup/Packed` with restic's `config` inside) adds
`"packed": true`.
