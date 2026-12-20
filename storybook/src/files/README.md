# Files

The file manager in the island: the glance in the pill (a picture at rest),
the app (sidebar, path bar, grid and list, search, selection, rubber band,
drag and drop, rename, delete with undo, the right click menus, Properties,
the Trash, Google Drive and the backup disk), and the Viewer a picture or a
video opens into.

## Stories

| Title | Stories |
|---|---|
| `Apps/Files/Browser` | Grid, List, Home, Recent, Search, Search nothing, Selected, Many selected, Rubber band, Item menu, Selection menu, Background menu, View options, Properties, Trash, Empty trash, Trash empty, Empty folder, Loading, Loading list, Read error, Pictures |
| `Apps/Files/Drive` | Backing up, Backed up, Upload limit, Signed out, Offline, Backup in properties, Backup disk |
| `Apps/Files/Editing` | Rename, Rename list, Rename taken, New folder, Delete undo, Drag, Drag held |
| `Apps/Files/Flows` | Browse rename open, Interactive |
| `Apps/Viewer/Viewer` | Picture, Portrait, Info, Video playing, Video paused, Trash undo, Grow, Zoom from grid, Interactive |

`Interactive` keys (Files): arrows move the selection (`Shift` extends), `Enter`
opens, `Space` opens the Viewer, `F2` renames, `Delete` moves to the Trash
(`Shift Delete` deletes forever there), `Ctrl A` selects all, `Ctrl F`
searches, `Ctrl Shift N` makes a folder, `Ctrl 1` and `Ctrl 2` pick Grid or
List, `Ctrl H` shows hidden files, `Alt Left` and `Alt Right` go back and
forward, typing jumps to a name, `Esc` closes one layer at a time (menu,
sheet, search, selection). Drag a picture onto a folder in the sidebar;
drag on the empty space for the rubber band; right click for the menus.

`Interactive` keys (Viewer): `Left` and `Right` step through the folder,
`Space` plays or pauses a video, `I` shows the info panel, `Delete` moves to
the Trash with Undo, `Esc` closes the panel, then the Viewer.

## Layout

```
files/
  FilesStory.jsx   the stage: the island in each view, the toast and the menu over it
  files-act.js     every action as a history step
  files-keys.js    the keyboard
  data/            the fictional folder tree, state, sizes, layout geometry
  browser/         sidebar, toolbar, path bar, grid, list, status line, states, drag layer
  parts/           kind icons, photos, item event helpers
  sheets/          Properties, the confirm dialogs, the Drive panel, the menus' items
  viewer/          the Viewer: head, well, transport, folder strip, info panel
  stories/         the stories
```

## Spec

Sources are `shell/` paths. "Proposed" is new here. Numbers worth diffing
are in `files.spec.json`.

### Frame

| What | Value | Source |
|---|---|---|
| App | 1040 x 680, radius 28 | `apps/files/FilesView.qml:34` |
| Sidebar | 200 wide, inset 12, radius 20, on `raised` | `Sidebar.qml:130`; the inset is proposed |
| Main column | x 224, 800 wide | `DeskFrame.qml:34` |
| Toolbar | 40 high at y 12 | `DeskToolbar.qml:17` |
| Body | y 62, 572 high | proposed (nothing scrolls under the status line) |
| Status line | 30 high at y 640, 12 px | `StatusLine.qml` |
| Sections in | sidebar 60, toolbar 120, body 170, status 220 ms after the grow | proposed |

### Browser

| What | Value | Source |
|---|---|---|
| Place row | 34 high (44 with a free space line), radius 10, glyph 16, label 14 | `PlaceRow.qml:63-104` |
| Backup mark | running accent, done faint, signed out danger, offline and limit warning | `PlaceRow.qml:46-61` |
| Grid | columns floor(w / 138), cell 156, ring radius 14, 3 px selected border | `FileGrid.qml:28-141` |
| List | header 28, rows 40, radius 10, Size 96, Modified 116 | `FileList.qml:25-34`, `FileRow.qml:44-169` |
| Search | 196 wide, the kit field | proposed (180 x 34 today) |
| View options | one menu: sort as checked rows, then hidden files | proposed (Sort and Hidden were two buttons) |
| Rename | 26 high field, radius 7, stem preselected | `FileRow.qml` rename field |
| Drag | proxy 48, fan 6, up to 18 counted | proposed |

### Sheets and Drive

| What | Value | Source |
|---|---|---|
| Properties | 420 wide, radius 24, thumb 64 | proposed |
| Dialog placement | centred on the content pane (right of the sidebar); the scrim covers the pane only, the sidebar stays lit and `inert`, a click on it closes the dialog | proposed |
| Confirm dialog | 360 wide, radius 24, Cancel next to the red answer | proposed |
| Drive states | the kit empty state, one line on the backup under it | `DrivePanel.qml:44-56`, `:135` |

### Viewer

| What | Value | Source |
|---|---|---|
| Head | 40 high at x 12, y 16 | `ViewerFrame.qml:99-148` |
| Well | at most 880 x 440 | proposed (a video and its strip fit a 720 desk) |
| Transport | 52 high, 12 under the well | `ViewerFrame.qml:99-148` |
| Folder strip | 80 high, thumbs 96 x 64 | `ViewerFrame.qml:99-148` |
| Info panel | 320 wide, 12 from the well | `InfoPanel.qml` |
| Island | 680 to 1040 wide, never wider than the Files app | proposed |

## Changes from today's Isla

- **Toolbar shows only what can act.** Empty Trash is hidden on an empty
  Trash, New folder while Drive is signed out or offline, and Grid or List
  with View options when there is nothing to arrange.
- **One View options menu.** Sort and Hidden files fold into a single menu
  with the sort as checked rows; the Shelf leaves the toolbar (it is in the
  item menu), so the path bar gets the room.
- **A right click menu for the empty space and for a selection.** The header
  says "3 items" and what needs one item is dimmed; Move to Trash is last
  and red.
- **The status line follows what is in hand.** Keys for one item, for many,
  for renaming and for the Trash; nothing offers New folder where a folder
  cannot be made (Trash, Recent, search, Drive states).
- **Rename says why.** A name already in the folder turns the field red and
  explains before Enter, which waits. The stem is preselected.
- **Delete is undoable.** A toast with Undo for 5.6 s; Undo brings the items
  back selected. Empty Trash asks once and says it cannot be undone.
- **Drag shows what is held.** A fanned proxy with a count, the folder under
  it in the accent, the path bar crumbs are targets too.
- **Empty, loading and error states** each say what happened and what to do;
  loading shows placeholders of the real layout and a bar in the status line.
- **Drive has words.** Signed out and Offline explain, keep the files safe in
  the copy and say what it means for the backup; the sidebar mark follows
  the backup (backing up, backed up, upload limit); the backup disk offers
  Eject.
- **The Viewer.** A picture or video opens from its glance or from a tile
  (the thumbnail grows into the well), with a folder strip to step through,
  an info panel, a playback transport, and Delete with Undo.
- **Keyboard.** Type to jump, `F2`, `Ctrl Shift N`, `Alt Left`, and `Esc`
  closing one layer at a time (menu, dialog, search, selection); focus returns
  to the item when a dialog closes, so the next `Esc` still reaches the list.
- **Loading list.** The list skeleton has name bars of varied widths, like the
  grid skeleton.

## Kit candidates

- Shared with Calendar from `calendar/parts/`: `Chip`, `KeyHints`, `Press`,
  `IslandStage`, and `clockedToast` (the toast on story time).
- The `PlaceRow` and the `EmptyState` use (neutral tone; a warning tone is
  wanted for Offline and Signed out).
- The rubber band and the drag proxy (`browser/DragLayer.jsx`): any list or
  grid that selects by dragging.
- The path bar with drop targets.
