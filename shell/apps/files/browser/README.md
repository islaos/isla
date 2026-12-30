# Browser

The folder on screen: its listing as a list or a grid, the path bar and the places column.

`FolderModel` asks the core for a folder already sorted and reloads it in place, so the views keep their scroll. Views only draw and report clicks and drags; selection, history and opening live in [`controllers/`](../controllers/README.md).

<!-- pages:start -->

## Small folders

- `band/`: The rubber band: its rectangle, its area and the scrolling at the edges.
- `folder/`: How `FolderModel` reads a listing in parts and compares its rows.
- `grid/`: The look of a grid tile, and which tiles a rubber band touches.
- `list/`: The list's header and the cells of a row.
- `path/`: The path bar's crumbs and its editing field.
- `place/`: The parts of a row in the places column.
- `sidebar/`: The groups of the places column, and the free space at its foot.

## Files

- `FileGrid.qml`: The Desk's grid view: thumbnail tiles with names, stretched to fill each row, folders taking drops.
- `FileList.qml`: The Desk's list view: a sortable header (name, size, modified) over one row per entry.
- `FileRow.qml`: One row of the Desk's list: glyph or preview, name, backup badge, a dim note, size and date, a drop target for folders.
- `FolderModel.qml`: One folder's listing from the core, in the core's sort order with folders first, reloaded in place on change.
- `ItemMouse.qml`: Pointer handling for list rows and grid tiles: select, open, context menu and drag.
- `PathBar.qml`: The Desk's breadcrumb path bar, which turns into a completing path field on Ctrl+L.
- `PlaceRow.qml`: One row of the Desk's places column: glyph or account letter, name, free space, trash count, eject or backup badge, and a drop target.
- `RenameField.qml`: Inline name editor for renames and new folders; Enter commits, Esc cancels.
- `RubberBand.qml`: Empty space under the Desk's list and grid: clears the selection and draws the rubber band.
- `Sidebar.qml`: The Desk's places column: home, recent, user folders and bookmarks, drives, trash, Google accounts and scanner, as drop targets.

<!-- pages:end -->
