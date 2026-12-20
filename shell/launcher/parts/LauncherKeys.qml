// The launcher's key routing: the keys that move the selection, and Enter, Delete, Backspace and Escape.
import QtQuick
import qs.services.state

QtObject {
    id: keys

    // The mode's body on screen (LauncherBody), the typed mode ("calc",
    // "emoji", "clip", "apps") and whether the field is empty.
    property var current: null
    property string mode: ""
    property bool fieldEmpty: true

    // The keys that move the selection: [in a list, in the emoji grid].
    // Up, Down, Tab, Shift+Tab; Ctrl+N/J and Ctrl+P/K too; the grid's
    // arrows walk it by cell and by row.
    readonly property var moves: ({
            [Qt.Key_Down]: [1, 8],
            [Qt.Key_Up]: [-1, -8],
            [Qt.Key_Tab]: [1, 1],
            [Qt.Key_Backtab]: [-1, -1],
            [Qt.Key_Right]: [0, 1],
            [Qt.Key_Left]: [0, -1]
        })
    readonly property var ctrlMoves: Object.assign({
        [Qt.Key_N]: [1, 8],
        [Qt.Key_J]: [1, 8],
        [Qt.Key_P]: [-1, -8],
        [Qt.Key_K]: [-1, -8]
    }, moves)

    // True when the key moved (or would move) the selection.
    function moveKey(event) {
        const pair = ((event.modifiers & Qt.ControlModifier) ? ctrlMoves : moves)[event.key];
        const delta = pair ? pair[mode === "emoji" ? 1 : 0] : 0;
        if (delta !== 0 && current)
            current.move(delta);
        return delta !== 0;
    }

    // Enter (Shift+Enter copies without pasting), Delete (a clipboard
    // item), Backspace on the empty field (out of a mode Super+V picked),
    // Escape.
    function actKey(event) {
        const k = event.key;
        if (k === Qt.Key_Escape)
            IslaState.closeLauncher();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter)
            current?.activate((event.modifiers & Qt.ShiftModifier) !== 0);
        else if (k === Qt.Key_Delete && mode === "clip")
            current?.remove();
        else if (k === Qt.Key_Backspace && fieldEmpty && IslaState.launcherMode !== "")
            IslaState.launcherMode = "";
        else
            return false;
        return true;
    }
}
