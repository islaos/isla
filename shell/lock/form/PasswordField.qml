// The lock's password field: 52 px on the input fill with the lock glyph, the hidden password, and the filled Unlock button; Enter or the button hands the password to PAM.
import QtQuick
import qs.apps.spotify.kit
import qs.services.lock
import qs.services.state
import qs.ui

// HANDOFF "Field" (lock: 52 high, radius 26, padding 0 6 0 16, gap 8):
// `input`, `lock` 16 `inkDim`, the password as dots `fs(14)`, a filled 40
// Unlock button (`chevronRight`). The focused field wears the 2 px
// `accent` ring, a failed one the `danger` ring. While PAM checks the
// placeholder reads "Unlocking" and the field takes no keys.
//
// Only the screen the compositor focuses gets keys, so only its field
// shows the ring and the caret. The caret is drawn here and never blinks
// (TextInput's own would redraw the screen twice a second while the lock
// sits idle). The password goes straight from the field to LockAuth and
// the field clears; a wrong one clears every screen's field.
Rectangle {
    id: field

    // The form is on screen (not leaving, not the countdown): it may hold
    // the keyboard.
    property bool active: true
    // The password check this field answers to (LockAuth; the greeter's
    // GreeterAuth has the same surface), and the words that name it.
    property var auth: LockAuth
    property string actionLabel: qsTrId("lock.passwordField.unlock")
    property string busyText: qsTrId("lock.passwordField.unlocking")
    // A turning ring around the button while the check runs.
    property bool spin: false

    function focusInput() {
        input.forceActiveFocus();
    }

    function submit() {
        if (field.auth.submit(input.text))
            input.text = "";
    }

    implicitHeight: 52
    radius: 26
    color: Theme.input

    Glyph {
        id: lockGlyph

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        size: 16
        color: Theme.inkDim
        text: Theme.glyph.lock
    }

    TextInput {
        id: input

        anchors.left: lockGlyph.right
        anchors.leftMargin: 8
        anchors.right: unlock.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        focus: field.active
        readOnly: field.auth.busy
        echoMode: TextInput.Password
        passwordCharacter: "\u2022"
        passwordMaskDelay: 0
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: Theme.ink
        selectionColor: Theme.accentTint
        selectedTextColor: Theme.ink
        renderType: Theme.textRendering
        clip: true

        // Its own caret blinks on a timer; this one is drawn below, still.
        onCursorVisibleChanged: if (cursorVisible)
            cursorVisible = false
        onTextEdited: field.auth.clearFailure()
        Keys.onPressed: event => LockKeyboard.noteKey(event, false)
        Keys.onReleased: event => LockKeyboard.noteKey(event, true)
        Keys.onReturnPressed: field.submit()
        Keys.onEnterPressed: field.submit()
        Keys.onEscapePressed: input.text = ""

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: (field.auth.busy ? field.busyText : qsTrId("lock.passwordField.password"))
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }

        Rectangle {
            x: input.cursorRectangle.x
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: Theme.fs(18)
            radius: 1
            color: Theme.accent
            visible: input.activeFocus && !field.auth.busy && input.text !== ""
        }
    }

    // A wrong password clears the field on every screen; so does a new
    // prompt in the same conversation (a second factor). A submit that
    // found no prompt yet goes out as the prompt comes.
    Connections {
        target: field.auth

        function onTriesChanged() {
            input.text = "";
        }

        function onPrompted() {
            if (field.auth.waiting && input.activeFocus)
                field.submit();
            else if (field.auth.prompts > 1)
                input.text = "";
        }
    }

    CircleButton {
        id: unlock

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        diameter: 40
        accent: true
        glyph: Theme.glyph.chevronRight
        label: field.actionLabel
        available: !field.auth.busy
        onClicked: field.submit()
    }

    Spinner {
        anchors.centerIn: unlock
        size: 28
        visible: field.spin && field.auth.busy
    }

    Rectangle {
        anchors.fill: parent
        radius: field.radius
        color: "transparent"
        border.width: 2
        border.color: field.auth.failure !== "" ? Theme.danger : Theme.accent
        visible: field.auth.failure !== "" || input.activeFocus
    }
}
