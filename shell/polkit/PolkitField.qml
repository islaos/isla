pragma ComponentBehavior: Bound

// The polkit dialog's password field: the key glyph, PAM's prompt as the placeholder, show or hide, and under it the error or PAM's own note. Cleared on every submit and failure.
import QtQuick
import qs.control.states
import qs.services.polkit
import qs.services.state

// HANDOFF "Field" (40 high, radius 20, `input`, key glyph 16 dim, 14 px
// text, faint placeholder; focus: a 2 px accent ring; error: a danger ring
// and danger text) and "States", error (8 under the field). The typed
// text lives only in the TextInput: submit() hands it to Polkit once and
// empties the field, and so does every failure (Polkit.cleared). A prompt
// that echoes (a one time code) shows as typed; read only while checking.
// Until `armed`, every key but Esc is swallowed and reported as `early`
// (the card's arming gate, as the pairing card's code field): keys meant
// for another window never type here nor press Enter.
Column {
    id: form

    property bool armed: false
    property bool shown: false
    readonly property bool hasError: Polkit.errorLine !== ""

    signal step(int dir)
    signal early

    function focusField() {
        field.focusField();
    }

    // The field empties once isla-system took the text (Polkit.cleared).
    function submit() {
        if (armed)
            Polkit.submit(field.text);
    }

    function clear() {
        field.text = "";
    }

    // One handler: Keys' per-key handlers run before onPressed and would
    // pass the gate. A held Esc or Enter repeats: only its first press
    // acts, so it never cancels or answers the request after this one.
    function pressed(event) {
        const acting = [Qt.Key_Escape, Qt.Key_Return, Qt.Key_Enter].includes(event.key);
        if (acting && event.isAutoRepeat) {
            event.accepted = true;
            return;
        }
        if (event.key === Qt.Key_Escape)
            Polkit.pressEscape();
        else if (!armed)
            early();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            submit();
        else if (event.key === Qt.Key_Tab)
            step(1);
        else if (event.key === Qt.Key_Backtab)
            step(-1);
        else
            return;
        event.accepted = true;
    }

    spacing: 0

    Connections {
        target: Polkit

        function onCleared() {
            field.text = "";
            form.shown = false;
        }
    }

    PolkitInput {
        id: field

        width: parent.width
        shown: form.shown
        hasError: form.hasError
        onKeyPressed: event => form.pressed(event)
        onToggled: form.shown = !form.shown
    }

    Item {
        width: parent.width
        height: line.visible ? line.height + 8 : 0

        ErrorLine {
            id: line

            x: 4
            y: 8
            width: parent.width - 8
            text: Polkit.errorLine
        }
    }

    Item {
        width: parent.width
        height: note.visible ? note.implicitHeight + 8 : 0

        Text {
            id: note

            x: 4
            y: 8
            width: parent.width - 8
            visible: text !== "" && !form.hasError
            text: Polkit.notice
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
