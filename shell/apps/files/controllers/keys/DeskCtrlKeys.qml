// The Desk's Alt and Ctrl shortcuts on the listing.
import QtQuick
import qs.services.state

QtObject {
    id: root

    required property var desk
    // The PathBar (`edit()`).
    required property var pathBar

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
        // Ctrl 1 Grid, Ctrl 2 List, as the mock sets them.
        actions[Qt.Key_1] = () => IslaState.setFilesPref("filesView", "grid");
        actions[Qt.Key_2] = () => IslaState.setFilesPref("filesView", "list");
        // The size of the list's previews; + is Shift = on many layouts.
        actions[Qt.Key_Equal] = () => root.desk.zoom.step("in");
        actions[Qt.Key_Plus] = actions[Qt.Key_Equal];
        actions[Qt.Key_Minus] = () => root.desk.zoom.step("out");
        actions[Qt.Key_0] = () => root.desk.zoom.step("reset");
        return actions;
    }
}
