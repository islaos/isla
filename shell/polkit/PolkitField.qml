pragma ComponentBehavior: Bound

// The polkit dialog's password field: the key glyph, PAM's prompt as the placeholder, show or hide, and under it the error or PAM's own note. Cleared on every submit and failure.
import QtQuick
import qs.control.parts
import qs.control.states
import qs.services.polkit
import qs.services.state
import qs.ui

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
        input.forceActiveFocus();
    }

    // The field empties once isla-system took the text (Polkit.cleared).
    function submit() {
        if (armed)
            Polkit.submit(input.text);
    }

    function clear() {
        input.text = "";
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
            input.text = "";
            form.shown = false;
        }
    }

    Rectangle {
        width: parent.width
        height: 40
        radius: 20
        color: Theme.input

        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: 22
            color: "transparent"
            border.width: 2
            border.color: form.hasError ? Theme.danger : Theme.accent
            visible: input.activeFocus || form.hasError
        }

        Glyph {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.inkDim
            text: Theme.glyph.key
        }

        TextInput {
            id: input

            x: 40
            width: eye.x - 8 - x
            height: 30
            anchors.verticalCenter: parent.verticalCenter
            verticalAlignment: TextInput.AlignVCenter
            echoMode: Polkit.echo || form.shown ? TextInput.Normal : TextInput.Password
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase | Qt.ImhHiddenText
            maximumLength: 511
            readOnly: Polkit.busy || Polkit.failed
            persistentSelection: false
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            color: form.hasError ? Theme.danger : Theme.ink
            selectionColor: Theme.accentTint2
            selectedTextColor: Theme.ink
            clip: true
            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
                visible: input.activeFocus && !Polkit.busy
            }

            Accessible.name: placeholder.text
            Accessible.passwordEdit: !Polkit.echo && !form.shown

            Keys.onPressed: event => form.pressed(event)

            Text {
                id: placeholder

                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: Polkit.placeholder
                font: input.font
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }

        RoundButton {
            id: eye

            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            visible: !Polkit.echo
            glyph: form.shown ? Theme.glyph.eyeOff : Theme.glyph.eye
            label: form.shown ? "Hide password" : "Show password"
            onClicked: form.shown = !form.shown
        }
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
