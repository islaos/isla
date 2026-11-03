// The Desk's keyboard: shortcuts on the listing, the keys a pick turns off, and keys in the save name field.
import QtQuick
import qs.services.state

QtObject {
    id: root

    // The Desk (FilesView): its controllers and panels.
    required property var desk
    // DeskContent (`columns`, `scanKey(event)`) and the PathBar (`edit()`).
    required property var content
    required property var pathBar

    // Ctrl shortcuts that stay on during a pick (they only look or move).
    readonly property var pickPassKeys: [Qt.Key_C, Qt.Key_L, Qt.Key_F, Qt.Key_H, Qt.Key_R, Qt.Key_1, Qt.Key_2]
    // Ctrl keys the save name field hands to the listing.
    readonly property var nameMoveKeys: [Qt.Key_L, Qt.Key_H, Qt.Key_R, Qt.Key_F, Qt.Key_1, Qt.Key_2]

    // True when the key did something (the event is then accepted).
    function handleKey(event) {
        const decided = desk.pick.picking ? pickKey(event) : undefined;
        if (decided !== undefined)
            return decided;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        if (desk.scanning && content.scanKey(event))
            return true;
        if (!listingTakes(ctrl, alt))
            return false;
        if (alt)
            return altKey(event.key);
        if (ctrl)
            return ctrlKey(event.key, (event.modifiers & Qt.ShiftModifier) !== 0);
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

    function printable(event) {
        return event.text.length === 1 && event.text.charCodeAt(0) > 32 && !(event.modifiers & Qt.MetaModifier);
    }

    function altKey(key) {
        const selection = desk.selection;
        if (key === Qt.Key_Left)
            desk.history.goBack();
        else if (key === Qt.Key_Right)
            desk.history.goForward();
        else if (key === Qt.Key_Up)
            desk.history.goUp();
        else if (key === Qt.Key_Return || key === Qt.Key_Enter)
            desk.showProperties(selection.entries()[0] || desk.folder.entries[selection.current]);
        else
            return false;
        return true;
    }

    function ctrlKey(key, shift) {
        const action = ctrlActions(shift)[key];
        if (action === undefined)
            return false;
        action();
        return true;
    }

    function ctrlActions(shift) {
        const selection = desk.selection;
        const ops = desk.ops;
        const actions = {};
        actions[Qt.Key_A] = () => selection.selectAll();
        actions[Qt.Key_C] = () => shift ? ops.copyPaths(selection.selectedPaths().length ? selection.selectedPaths() : [root.desk.folder.path]) : ops.copySelection(false);
        actions[Qt.Key_X] = () => {
            if (!root.desk.folder.isTrash)
                ops.copySelection(true);
        };
        actions[Qt.Key_V] = () => shift ? ops.dropShelf(false) : ops.paste();
        actions[Qt.Key_N] = () => {
            if (shift)
                ops.newFolder();
        };
        actions[Qt.Key_D] = () => ops.addToShelf(selection.selectedPaths());
        actions[Qt.Key_S] = () => {
            if (shift)
                root.desk.shelfOpen = !root.desk.shelfOpen;
        };
        actions[Qt.Key_L] = () => root.pathBar.edit();
        actions[Qt.Key_F] = () => root.desk.openSearch("");
        actions[Qt.Key_H] = () => IslaState.setFilesPref("filesHidden", !IslaState.filesHidden);
        actions[Qt.Key_P] = () => root.desk.printPaths(ops.local(selection.entries().filter(e => !e.dir).map(e => e.path)));
        actions[Qt.Key_R] = () => root.desk.history.refresh();
        actions[Qt.Key_1] = () => IslaState.setFilesPref("filesView", "list");
        actions[Qt.Key_2] = () => IslaState.setFilesPref("filesView", "grid");
        return actions;
    }

    function plainKey(event, shift) {
        const action = plainActions(shift)[event.key];
        if (action !== undefined)
            return action() !== false;
        // Any printable character starts a search with it ("/" or "~"
        // start a path).
        if (printable(event)) {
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
        const count = desk.folder.entries.length;
        const selection = desk.selection;
        const move = delta => () => selection.moveCursor(delta, shift);
        const actions = {};
        actions[Qt.Key_Escape] = () => root.escapeKey();
        actions[Qt.Key_Up] = move(-columns);
        actions[Qt.Key_Down] = move(columns);
        actions[Qt.Key_Left] = grid ? move(-1) : () => false;
        actions[Qt.Key_Right] = grid ? move(1) : () => false;
        actions[Qt.Key_PageUp] = move(-columns * 8);
        actions[Qt.Key_PageDown] = move(columns * 8);
        actions[Qt.Key_Home] = move(-count);
        actions[Qt.Key_End] = move(count);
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

    // Keys during a pick, before the Desk's: true or false when decided
    // here, undefined to let handleKey go on. Edits that move, delete or
    // print are off; typing during a save goes to the name.
    function pickKey(event) {
        if (desk.rename.path !== "" || desk.searching)
            return undefined;
        if (event.modifiers & Qt.ControlModifier)
            return pickCtrlKey(event.key);
        if (event.modifiers & Qt.AltModifier)
            return undefined;
        if (event.key === Qt.Key_Delete || event.key === Qt.Key_F2)
            return true;
        if (desk.pick.save && printable(event)) {
            desk.pick.typeName(event.text);
            return true;
        }
        return undefined;
    }

    function pickCtrlKey(key) {
        const pick = desk.pick;
        if (key === Qt.Key_A) {
            if (!pick.save)
                return pick.many ? undefined : true;
            pick.nameField.forceActiveFocus();
            pick.nameField.selectAll();
            return true;
        }
        if (key === Qt.Key_N)
            return pick.save || pick.folders ? undefined : true;
        return pickPassKeys.indexOf(key) >= 0 ? undefined : true;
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
