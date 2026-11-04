# Google Drive in Isla Files

Google Drive accounts as places in Isla Files, browsable like a drive, and
folders backed up to them every night. The mock is
`~/Projects/setup/isla/mocks/files-drive/v5-folders-places.html` (direction
5, "Backed up folders" with "Accounts as places"); its shots are the visual
source of truth for every state below.

## Pieces

```
 Isla Files (QML)                       isla-files (Rust core)
 ┌────────────────────────────────┐     ┌────────────────────────────────┐
 │ Sidebar: Google Drive section  │     │ drive/: accounts, places,      │
 │ Desk on drive:<remote>/...     │ ──▶ │  list (rclone lsjson), about,  │
 │ Files.drive (DriveBackups.qml) │     │  backups config and state,     │
 │ drive/: setup, mirror, strips  │ ◀── │  plan (dry run), driveCopy job,│
 └────────────────────────────────┘     │  connect, run and stop         │
                                        └──────────────┬─────────────────┘
 systemd --user                                        │ rclone
 isla-drive-backups.timer (every 15 min, Persistent)   ▼
  └─ isla-files drive due ─▶ isla-files drive run <id> ─▶ rclone copy/sync
```

- **rclone does the work.** Accounts are rclone remotes of type `drive` in
  the user's `rclone.conf`. Isla never sees a password or a token: a new
  account's section is written into `rclone.conf` (the OAuth client
  secret never on a command line), then `rclone config reconnect` opens
  Google's page in the browser. The list of remotes is cached until
  `rclone.conf` changes. `ISLA_RCLONE` replaces the `rclone` binary (the
  sandbox's fake).
- **A backup run is its own process**, `isla-files drive run <id>`, under
  `systemd-run --user` when there is a user manager, so it survives the
  island restarting and the timer and "Back up now" start the same thing.
  It writes its state file at most once a second; the core watches the
  state directory and tells the island.
- **Nightly is a timer, not the island.** `isla-drive-backups.timer`
  (Home Manager module) runs `isla-files drive due` every 15 minutes with
  `Persistent=true`, so a run missed while the machine slept happens when
  it wakes, and waiting runs (offline, Google's daily limit) resume on
  their own.

## Decisions

- Two modes, never two way sync: **Copy** is `rclone copy` (nothing in
  Drive is ever removed); **Mirror** is `rclone sync` (Drive matches the
  folder). Both pass `--backup-dir` so replaced and removed files move to
  `<dest parent>/Older versions/<YYYY-MM-DD>/<dest name>` instead of being
  lost. Bisync is not offered.
- Turning on Mirror, and every manual Mirror run whose dry run removes
  anything, shows the dry run first (counts and the first removals).
  Scheduled Mirror runs pass `--max-delete 50`: a night that would remove
  more stops with `tooManyDeletes` and waits for the user.
- No Mirror run, manual or scheduled, empties Drive: a source that is
  missing or empty (an unmounted disk, a cleared folder) fails with
  "{source} is empty or missing, so nothing in Drive was changed", and a
  dry run that would remove files while copying and keeping none stops
  with `tooManyDeletes`.
- **Packed** is a third mode, for folders of many small files (frames,
  projects, code): restic packs them into one encrypted repository per
  account (`Backup/Packed`), because Google accepts only about two new
  files a second and a folder of 8000 frames would take hours as files.
  In Drive the repository is opaque; Isla browses it through `restic
  mount` (versions by date), previews from it with Quick Look, and
  restores by copying out. Kept: 7 daily, 4 weekly, 12 monthly versions.
  The repository password comes from a file the Home Manager option
  `modules.isla.drive.resticPasswordFile` names (a SOPS secret); without
  it Packed is not offered. Losing that password loses the backup.
- A packed run that finds the repository locked runs `restic unlock`
  once (stale locks only: a run killed, or cut off while it removed its
  lock, would otherwise block every later one) and tries again; a lock a
  live restic holds stays, and the run waits as `locked`. A prune that
  fails leaves the run done, says why on its strip and is tried after the
  next run. Nothing writes into `Backup/Packed` but restic: no drop, new
  folder or Drive copy there, and no Mirror holding it.
- A packed mount stops 10 minutes after its last use, never while a
  restore copy runs from it or a file in it is open (the unmount answers
  busy); Files starts it again as it shows a packed folder. Copying a
  version's "Latest" restores the version it names, not restic's link.
- Every run passes `--drive-stop-on-upload-limit`: Google's 750 GB a day
  per account ends the run with `uploadLimit`, retried 24 hours after it
  started.
- Default destination: `Backup/<hostname>/<folder name>` in the chosen
  account, made unique with " 2", " 3" (the core picks it when the island
  sends no `dest`). No two backups of an account share a Drive folder: a
  destination that equals, holds or sits inside another's (or its `Older
  versions`) is refused. Default schedule: every day at 03:00.
- An account's label (Pessoal, Trabalho) is Isla's, kept in
  `$XDG_CONFIG_HOME/isla/drive.json`; by default the remote name without a
  leading `gdrive-` or `drive-`, first letter upper case.
- Connecting a new account reuses the `client_id` and `client_secret` of an
  existing drive remote when there is one, so every account uses the
  user's own OAuth client; without one, rclone's default client.
- Account e-mail addresses are not shown: rclone does not report them.
- Quick Look (Space, and Enter on a Drive file) previews Drive files
  without downloading them: pictures, videos and audio stream from a local
  `rclone serve http` (a random token in every URL, byte ranges for
  seeking), text reads its first bytes, and a PDF is copied into memory
  (`$XDG_RUNTIME_DIR`) for Qt's viewer. Opening a Drive file in an app and
  thumbnails in the grid are not offered.
- No pill or glance for backups, and no separate Backup page (not in
  direction 5).

## States

|State|Reason|Shown as|Leaves it|
|---|---|---|---|
|`idle`||no badge (never run) or the green cloud (`lastSuccess` set)|a run|
|`running`||ring on the folder and its sidebar row, the folder's blue strip with live numbers, cloud on the account|`done`, `failed`, `waiting`, `idle` (stopped)|
|`done`||green cloud, green strip "Backed up to {label}" for 10 s after it ends|next run|
|`waiting`|`offline`|wifi off badge, "waits for the internet"|`due` retries every tick|
|`waiting`|`uploadLimit`|hourglass, "continues {retryAt}"|`due` after `retryAt`|
|`waiting`|""|hourglass, "Waiting to back up to {label}"|`due` on its next tick, as a scheduled run|
|`failed`|`signedOut`|red, Reconnect on the folder strip and the account|Reconnect: the core sets it `waiting` ""|
|`failed`|`tooManyDeletes`|red, "would remove N files", Review|manual run after the dry run|
|`failed`|`error`|red, rclone's message|next run|

## Trying it

`docs/sandbox.md`, "Google Drive": the sandbox puts `tools/drive/fake_rclone.py`
behind `ISLA_RCLONE`, with two fake accounts and switches for each failure.
The wire is `packages/isla-files/PROTOCOL.md`, "Google Drive".
