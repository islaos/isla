// The mail app's keyboard, Gmail's keys: j k move, Enter or o open, u back, e # ! s, Shift+U, r a f, z undo, / search, g then i inbox, Esc layering.
import QtQuick

QtObject {
    id: keys

    required property MailState mail
    // A text field has the keyboard: its keys stay with it.
    property bool typing: false
    // The Undo of the toast on screen, or null.
    property var undo: null
    // The reader's copy of a selection in an HTML body (Ctrl+C).
    property var copy: null

    // "g" was pressed: the next key picks a box.
    property bool goPending: false
    readonly property Timer goTimer: Timer {
        interval: 1500
        onTriggered: keys.goPending = false
    }

    signal closeWanted

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            back();
            return true;
        }
        if (typing)
            return false;
        const mods = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier);
        if (mods === Qt.ControlModifier && event.key === Qt.Key_C && copy) {
            copy();
            return true;
        }
        if (mods !== 0)
            return false;
        if (goPending)
            return go(event.key);
        const action = actions(event)[event.key];
        if (!action)
            return false;
        action();
        return true;
    }

    // Esc closes the innermost thing: the draft (only while empty), the reader, the search, then the app.
    function back() {
        const s = mail;
        if (s.draft && !typing && s.draft.text === "") {
            s.replies.discard();
            return;
        }
        if (typing) {
            s.keysRequested();
            return;
        }
        if (s.reading) {
            s.closeReader();
            return;
        }
        if (s.beforeSearch) {
            s.triage.search("");
            return;
        }
        closeWanted();
    }

    function go(key) {
        goPending = false;
        goTimer.stop();
        const boxes = {};
        boxes[Qt.Key_I] = "inbox";
        boxes[Qt.Key_S] = "starred";
        boxes[Qt.Key_T] = "sent";
        boxes[Qt.Key_D] = "drafts";
        boxes[Qt.Key_A] = "all";
        const box = boxes[key];
        if (!box)
            return false;
        mail.triage.goBox(box, box === "inbox" ? "primary" : "");
        return true;
    }

    function actions(event) {
        const s = mail;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const a = {};
        a[Qt.Key_J] = () => s.move(1);
        a[Qt.Key_Down] = () => s.move(1);
        a[Qt.Key_K] = () => s.move(-1);
        a[Qt.Key_Up] = () => s.move(-1);
        a[Qt.Key_Return] = () => s.openCursor();
        a[Qt.Key_Enter] = () => s.openCursor();
        a[Qt.Key_O] = () => s.openCursor();
        a[Qt.Key_U] = shift ? () => s.triage.markUnread() : () => s.closeReader();
        a[Qt.Key_E] = () => s.triage.remove("archive");
        a[Qt.Key_NumberSign] = () => s.triage.remove("trash");
        a[Qt.Key_Delete] = () => s.triage.remove("trash");
        a[Qt.Key_Exclam] = () => s.triage.remove("spam");
        a[Qt.Key_S] = () => s.triage.toggleStar();
        a[Qt.Key_R] = () => s.replies.reply("reply");
        a[Qt.Key_A] = () => s.replies.reply("replyAll");
        a[Qt.Key_F] = () => s.replies.reply("forward");
        a[Qt.Key_Slash] = () => s.searchFocusRequested();
        a[Qt.Key_Z] = () => {
            if (keys.undo)
                keys.undo();
        };
        a[Qt.Key_G] = () => {
            keys.goPending = true;
            keys.goTimer.restart();
        };
        return a;
    }
}
