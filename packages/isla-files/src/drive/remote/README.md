# Drive accounts

The Google accounts: signing in, their storage, their listings and copies into them.

A listing answers at once from the copy in `cache/` and is read again in the background; `dirChanged` tells the island when it differs. Whatever writes to Drive must drop the copies of the folders it touched, in `cache/drops.rs`.

<!-- pages:start -->

## Small folders

- `cache/`: The Drive listing cache (PROTOCOL.md, "Google Drive", "Listing cache"): a kept copy answers `list` at once and is read again in the background, with `dirChanged` when it differs; the subfolders of a listing are read ahead (both two at a time, prefetch.rs); writes drop the copies of the folders they touch; the copies live in `$XDG_CACHE_HOME/isla/drive`.
- `connect/`: The sign in process: its start, its events and its end.
- `tests/`: Tests of Drive listings.

## Files

- `about.rs`: The accounts as places: their storage (`rclone about --json`) from a cache that never waits for the network, asked again in the background when older than 10 minutes and after runs, copies and connects.
- `accounts.rs`: The remotes rclone has (`rclone listremotes --long`), cached until rclone.conf (the file `rclone config file` names) changes or Isla changes them, and new sections written into that file.
- `connect.rs`: Signing in: `driveConnect` (a new remote named from its label, its section written into rclone.conf with the OAuth client of an existing drive remote, then `rclone config reconnect`) and `driveReconnect`, both through the browser, and their cancel, which waits for the old sign in to end.
- `copy.rs`: Changing an account: `driveMkdir`, and `driveCopy`, a job that runs `rclone copy` once per source with its stats as the job's progress; neither writes into the packed backups' repository.
- `list.rs`: `list` on a Drive path: one level of `rclone lsjson`, kept by the listing cache, as Entries with the backups' destinations, their `Older versions` folders and the account's packed repository marked when answering (never kept).
- `mod.rs`: The Google accounts: rclone remotes of type `drive`, their places and listings, and the commands on them (mkdir, copy, connect, rename).
- `tests.rs`: Tests of the accounts: remote names, listremotes, config dump and config file output, new rclone.conf sections, `about` answers, Drive listings with their annotations, and no writes into the packed repository.

<!-- pages:end -->
