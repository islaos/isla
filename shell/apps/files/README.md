# Isla Files

The file manager and file picker, called the Desk in the code.

QML draws and sends intent; everything that touches the disk, a device or the network runs in the `isla-files` Rust process.

- `Files.qml` is the singleton, shared by every monitor. It runs the process and holds the shelf, places, jobs, picks and Drive. Views call `Files.request` and listen to its signals.
- `FilesView.qml` is the Desk on one monitor. It passes itself as `desk` to its three parts: the controllers (`controllers/`, what happens), the frame (`desk/`, what is drawn) and the overlays (sheets and menus over it).

To add an action: the command goes in the Rust process and its protocol, the function in `controllers/`, and the button, key or menu row calls that function.

- The process behind it: [`packages/isla-files`](../../../packages/isla-files/README.md)
- Messages between the two: [`PROTOCOL.md`](../../../packages/isla-files/PROTOCOL.md)
- Google Drive decisions: [`docs/drive`](../../../docs/drive/README.md)

<!-- pages:start -->

## Modules

- [`browser/`](browser/README.md): The folder on screen: its listing as a list or a grid, the path bar and the places column.
- [`controllers/`](controllers/README.md): What the Desk does, with nothing drawn: navigation, selection, file operations, keys, drag and picks.
- [`drive/`](drive/README.md): The Google Drive screens of Isla Files: connecting an account, setting up a folder backup and following it.
- [`print/`](print/README.md): Printing from Isla Files: choosing a printer and its options, and following each job to the end.
- [`search/`](search/README.md): Find, the search panel of Isla Files, opened by typing anywhere on the Desk.

## Small folders

- `cloud/`: `BackupMark.qml`, `DeskTip.qml`, `DrivePanel.qml` and 3 more
- `core/`: `DriveBackups.qml`, `DrivePacked.qml`, `JobList.qml` and 12 more
- `desk/`: `DeskContent.qml`, `DeskFrame.qml`, `DeskOverlays.qml` and 12 more
- `jobs/`: `JobLine.qml`, `JobStrip.qml`
- `menus/`: `DeskMenus.qml`, `FolderItems.qml`, `ItemMenu.qml` and 3 more
- `picker/`: `PickBud.qml`, `PickButton.qml`, `PickChip.qml` and 15 more
- `quicklook/`: `QuickLook.qml`, `QuickLookCard.qml`, `QuickLookController.qml` and 12 more
- `scan/`: `ScanController.qml`, `ScanView.qml`, `scan-caps.js` and 11 more
- `sheets/`: `ConfirmSheet.qml`, `ConflictActions.qml`, `ConflictApplyAll.qml` and 6 more
- `shelf/`: `ShelfActions.qml`, `ShelfPanel.qml`, `ShelfRow.qml`
- `widgets/`: `DemoBlur.qml`, `DeskButton.qml`, `EmptyState.qml` and 4 more

## Files

- `FileIcons.qml`: Nerd Font glyphs for file kinds, places and actions, and the tint each file kind gets.
- `Files.qml`: Isla Files client: runs the isla-files core over stdio and shares its state (shelf, places, jobs, picks, Drive).
- `FilesView.qml`: Isla Files, the Desk: the file manager activity that wires the Desk's controllers to its frame and overlays.
- `file-glyphs.js`: Nerd Font (Material Design) codepoints for file kinds, places and actions.

<!-- pages:end -->
