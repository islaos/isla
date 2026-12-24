# Google Drive

Google Drive through rclone: accounts as places, browsing, copies, previews and folder backups.

A backup copies, mirrors or packs a folder; packed ones go through restic. A run is a process of its own, `isla-files drive run`, so it survives the island, and it leaves its state in a file the commands read.

- Decisions and backup states: [`docs/drive`](../../../../docs/drive/README.md)
- The screens: [`shell/apps/files/drive`](../../../../shell/apps/files/drive/README.md)

<!-- pages:start -->

## Modules

- [`remote/`](remote/README.md): The Google accounts: signing in, their storage, their listings and copies into them.

## Small folders

- `backup/`: Folders backed up to Drive: the backup commands, each backup's status from its run's state file, whether packed backups can be made, the retry after a sign in, and `isla-files drive due`.
- `preview/`: Quick Look on Drive files without saving them (PROTOCOL.md, "Google Drive", "Previews"): `driveUrl` streams from a local `rclone serve http`, `driveFetch` copies a PDF into memory, `readText` cats the start.
- `rclone/`: Running rclone (`ISLA_RCLONE`, else `rclone` on PATH): short commands whose stdout is the answer, and long ones whose JSON log on stderr reports progress, with a stop that ends them.
- `restic/`: restic on an account's packed repository (PROTOCOL.md, "Packed backups"): `ISLA_RESTIC`, else `restic`, with the repository (`rclone:<remote>:Backup/Packed`, or `ISLA_RESTIC_LOCAL/<remote>`), the password file of `ISLA_RESTIC_PASSWORD_FILE`, rclone's options and `/run/wrappers/bin` first on PATH; short commands, long ones whose JSON lines report progress, the repository made on first use (one maker at a time per account), and stale locks removed.

## Files

- `config.rs`: `$XDG_CONFIG_HOME/isla/drive.json`: the accounts' labels and the backups, read whole and written atomically under one lock.
- `mod.rs`: Google Drive through rclone (PROTOCOL.md, "Google Drive"; design in docs/drive/README.md): accounts as places, browsing, copies, sign in, folder backups (packed ones through restic), Quick Look previews, packed backups' mounts and the `isla-files drive` command lines.
- `path.rs`: Drive paths, `drive:<remote>` or `drive:<remote>/<path>`: parsing, the rclone target they name, and the refusal of commands that only take local paths.
- `tests.rs`: Tests of Drive paths and the drive.json config.

<!-- pages:end -->
