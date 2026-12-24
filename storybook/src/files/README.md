# Files

The file manager in the island: the glance in the pill (a picture at rest),
the app (sidebar, path bar, grid and list, search, selection, rubber band,
drag and drop, rename, delete with undo, the right click menus, Properties,
the Trash, Google Drive and the backup disk), and the Viewer a picture or a
video opens into.

`FilesStory.jsx` is the stage for Files and the Viewer: one history that sizes the
island for the view. `files-act.js` turns each action into a history step.
`files.spec.json` holds the numbers to compare with the shell.

- [Design](DESIGN.md): stories and keys, spec tables, changes from the shell.

<!-- pages:start -->

## Small folders

- `act/`: What each action patches: navigation, editing, menus and toasts.
- `browser/`: The Files app: sidebar, toolbar, path bar, grid, list, states and drag layer.
- `data/`: The fictional folder tree, the stories' state, formats and layout sizes.
- `parts/`: Kind icons, generated pictures and the events of a file row.
- `sheets/`: Properties, confirm dialogs, the Drive panel and the menu items.
- `stories/`: The Files and Viewer stories.
- `viewer/`: The Viewer: head, transport, folder strip and info panel.

## Files

- `FilesStory.jsx`: The story wrapper every Files and Viewer screen shares: one history over filesBase, the island sized for the pill, the Files app or the Viewer, each view revealed in story time, the right click menus, the toast and the keyboard.
- `files-act.js`: The Files Interactive story's handlers over `send`: going places, selecting, opening, renaming, new folders, moving to the Trash with Undo, dropping, the menus and the sheets.
- `files-keys.js`: The Files and Viewer keyboard: arrows, Enter, F2, Delete, Ctrl A, Ctrl Shift N, Ctrl F, the views and history in the browser; paging, play, info and Trash in the Viewer; Escape closing one layer at a time.

<!-- pages:end -->
