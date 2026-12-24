# Controllers

What the Desk does, with nothing drawn: navigation, selection, file operations, keys, drag and picks.

`wiring/` builds the controllers and connects them: `DeskCore` the data ones, `DeskInput` the ones that react to the user, `DeskFocus` where the keyboard goes. A controller receives the others it needs as properties and reports back with signals.

<!-- pages:start -->

## Small folders

- `history/`: `DeskReveal.qml`, `DeskSteps.qml`, `DeskWatch.qml`
- `keys/`: `DeskCtrlKeys.qml`, `DeskPickKeys.qml`
- `ops/`: `DeskOpsBase.qml`, `DeskOpsFiles.qml`, `DeskOpsMake.qml`
- `pick/`: `DeskPickAnswer.qml`, `DeskPickSave.qml`
- `selection/`: `DeskSelectionSync.qml`
- `wiring/`: `DeskCore.qml`, `DeskFocus.qml`, `DeskInput.qml`

## Files

- `DeskDnd.qml`: The Desk's drag and drop: what a drag carries, dropping it on a folder or a Drive place, shelf drags, and drags out of the island.
- `DeskHistory.qml`: The Desk's navigation: the folder on screen, back and forward history, reloads and what to select after them.
- `DeskKeys.qml`: The Desk's keyboard: shortcuts on the listing, the keys a pick turns off, and keys in the save name field.
- `DeskOpener.qml`: What opening does on the Desk: enter folders, unpack archives, hand files to apps, preview (Drive files only preview), answer a pick.
- `DeskOps.qml`: The Desk's file operations through the core: copy, move, trash, delete, paste, new, archives, shelf, eject.
- `DeskPick.qml`: A file pick on the Desk (Files.pick on this monitor): the folder it starts in, the save name, the answer.
- `DeskRename.qml`: The Desk's inline rename: which entry is being renamed, and committing or cancelling the edit.
- `DeskSelection.qml`: The Desk's selection by path (so a reload keeps it), its keyboard cursor and the Shift anchor.
- `pick-spec.js`: Pure helpers reading a pick's spec: the listing filter from its globs and MIME types, and the pick's labels.

<!-- pages:end -->
