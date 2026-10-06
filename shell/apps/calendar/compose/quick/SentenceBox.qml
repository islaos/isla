// Quick add's two-line sentence field (radius 18, 15 px): Enter submits, Shift+Enter breaks the line, Esc goes to the view.
import QtQuick
import qs.services.state

Rectangle {
    id: box

    property alias text: edit.text
    property alias cursorPosition: edit.cursorPosition
    // The text edit itself (owners give it the keyboard).
    readonly property alias field: edit

    signal submit

    implicitHeight: 64
    radius: 18
    color: Theme.fill
    border.width: edit.activeFocus ? 1.5 : 0
    border.color: Theme.accent

    TextEdit {
        id: edit

        x: 14
        y: 10
        width: parent.width - 28
        height: 44
        clip: true
        wrapMode: TextEdit.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        Accessible.name: "New event, write it as you would say it"
        Keys.onPressed: event => {
            if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                event.accepted = true;
                box.submit();
            }
        }

        Text {
            width: parent.width
            visible: edit.text === ""
            text: "Coffee with Joana Friday 9:30 for 30 min #personal with meet"
            wrapMode: Text.Wrap
            font: edit.font
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => {
            edit.forceActiveFocus();
            mouse.accepted = false;
        }
    }
}
