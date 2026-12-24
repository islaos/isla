# Google Drive sheets

The Google Drive screens of Isla Files: connecting an account, setting up a folder backup and following it.

These files only show and ask. The accounts, the backups and their commands are `Files.drive`, in `core/`, and the work is done by the Rust process.

- State and commands: [`core/DriveBackups.qml`](../core/DriveBackups.qml)
- The Rust side: [`src/drive`](../../../../packages/isla-files/src/drive/README.md)
- Backup modes and decisions: [`docs/drive`](../../../../docs/drive/README.md)

<!-- pages:start -->

## Small folders

- `connect/`: The parts of the sheet that connects an account.
- `folders/`: The parts of the Drive folder picker.
- `mirror/`: The parts of the sheet shown before Mirror removes files.
- `setup/`: The sheet that sets up or changes a folder backup.

## Files

- `Avatar.qml`: A Google account's mark: the first letter of its label in a circle of the account's hue.
- `BackupStrip.qml`: The strip over a backed up folder (running, done, failed, waiting) or over a Drive folder a backup fills.
- `ConnectSheet.qml`: Connecting a Google account: name it, continue in the browser, wait for Google, then done or failed.
- `DriveMenu.qml`: The Google Drive rows of the Desk's menus: back up a folder or change its backup, browse a packed one's versions, copy once, connect.
- `FolderPicker.qml`: A small Drive folder picker: walk an account's folders, make one, and choose where something goes.
- `MirrorSheet.qml`: Before Mirror removes anything from Drive: the dry run's counts, the first removals, and where they go.
- `SheetHead.qml`: The head of a Drive sheet: a glyph tile, a bold title and a dim line under it.
- `StripActions.qml`: The buttons on a backup strip: Stop, Back up now, Show in Drive or Browse versions, Reconnect, Review, the way back, and the menu.
- `StripRun.qml`: A running backup's numbers in its folder strip: the bar, counts, speed, time left and the files going up.

<!-- pages:end -->
