// The Desk's keyboard: shortcuts on the listing, the keys a pick turns off, and keys in the save name field.
import QtQuick
import qs.apps.files.controllers.keys
import qs.services.state

QtObject {
    id: root

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    // DeskContent (`columns`, `activeView`, `scanKey(event)`) and the PathBar (`edit()`).
    required property var content
    required property var pathBar

    readonly property DeskCtrlKeys ctrlKeys: DeskCtrlKeys {
        desk: root.desk
        pathBar: root.pathBar
    }
    readonly property DeskPickKeys pickKeys: DeskPickKeys {
        desk: root.desk
    }

    // Ctrl keys the save name field hands to the listing.
    readonly property var nameMoveKeys: [Qt.Key_L, Qt.Key_H, Qt.Key_R, Qt.Key_F, Qt.Key_1, Qt.Key_2, Qt.Key_Equal, Qt.Key_Plus, Qt.Key_Minus, Qt.Key_0]

    // True when the key did something (the event is then accepted).
    function handleKey(event) {
        const decided = desk.pick.picking ? pickKeys.decide(event) : undefined;
        if (decided !== undefined)
            return decided;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        if (desk.scanning && content.scanKey(event))
            return true;
        if (!listingTakes(ctrl, alt))
            return false;
        if (alt)
            return ctrlKeys.altKey(event.key);
        if (ctrl)
            return ctrlKeys.ctrlKey(event.key, (event.modifiers & Qt.ShiftModifier) !== 0);
        return plainKey(event, (event.modifiers & Qt.ShiftModifier) !== 0);
    }

    function listingTakes(ctrl, alt) {
        // The scanner gets the keys first (Esc discards its session and
        // closes it); only shortcuts get past it, so typing never starts
        // a search behind it.
        if (desk.scanning && !ctrl && !alt)
            return false;
        // Keys a text field passed on (Up in a rename field, Backspace in
        // an empty search) must not act on the listing behind it.
        if (desk.rename.path !== "" && !ctrl)
            return false;
        return !(desk.searching && !ctrl && !alt);
    }

    function plainKey(event, shift) {
        const action = plainActions(shift)[event.key];
        if (action !== undefined)
            return action() !== false;
        // Any printable character starts a search with it ("/" or "~"
        // start a path).
        if (pickKeys.printable(event)) {
            desk.openSearch(event.text);
            return true;
        }
        return false;
    }

    // Keys on the listing; an action that returns false leaves the key
    // to others.
    function plainActions(shift) {
        const grid = IslaState.filesView === "grid";
        const columns = grid ? content.columns : 1;
        const selection = desk.selection;
        const page = columns * desk.zoom.pageRows(content.activeView.height);
        const move = delta => () => selection.moveCursor(delta, shift);
        const actions = {};
        actions[Qt.Key_Escape] = () => root.escapeKey();
        actions[Qt.Key_Up] = move(-columns);
        actions[Qt.Key_Down] = move(columns);
        actions[Qt.Key_Left] = grid ? move(-1) : () => false;
        actions[Qt.Key_Right] = grid ? move(1) : () => false;
        actions[Qt.Key_PageUp] = move(-page);
        actions[Qt.Key_PageDown] = move(page);
        actions[Qt.Key_Home] = move(-desk.folder.entries.length);
        actions[Qt.Key_End] = move(desk.folder.entries.length);
        actions[Qt.Key_Return] = () => root.desk.opener.openSelection();
        actions[Qt.Key_Enter] = actions[Qt.Key_Return];
        actions[Qt.Key_Backspace] = () => root.desk.history.goUp();
        actions[Qt.Key_Delete] = () => root.deleteSelection(shift);
        actions[Qt.Key_F2] = () => root.desk.rename.start();
        actions[Qt.Key_F5] = () => root.desk.history.refresh();
        actions[Qt.Key_Space] = () => root.desk.opener.previewSelection();
        return actions;
    }

    // Esc: the scanner, else the selection, else the Desk itself.
    function escapeKey() {
        if (desk.scanning)
            desk.scanning = false;
        else if (desk.selection.count > 0)
            desk.selection.clear();
        else
            IslaState.closeFiles();
    }

    // Del trashes (in the Trash, or with Shift, deletes for good).
    function deleteSelection(shift) {
        const paths = desk.selection.selectedPaths();
        if (shift || desk.folder.isTrash)
            desk.ops.deleteForever(paths);
        else
            desk.ops.trash(paths);
    }

    // Keys in the save name field: Enter saves, Esc gives the pick up,
    // and the listing still moves from there.
    function nameKey(event) {
        const key = event.key;
        if (key === Qt.Key_Return || key === Qt.Key_Enter) {
            desk.pick.accept();
            return true;
        }
        if (key === Qt.Key_Escape) {
            IslaState.closeFiles();
            return true;
        }
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const moves = [Qt.Key_Up, Qt.Key_Down, Qt.Key_PageUp, Qt.Key_PageDown].indexOf(key) >= 0;
        if (moves || (event.modifiers & Qt.AltModifier) || (ctrl && nameMoveKeys.indexOf(key) >= 0))
            return handleKey(event);
        return false;
    }
}
