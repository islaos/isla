// Quick add's sentence field (48 high, radius 16, 15 px): Enter submits, Tab asks for more options, Esc goes to the view.
import QtQuick
import qs.services.state

Rectangle {
    id: box

    property alias text: edit.text
    property alias cursorPosition: edit.cursorPosition
    // The text edit itself (owners give it the keyboard).
    readonly property alias field: edit

    signal submit
    signal more

    implicitHeight: 48
    radius: 16
    color: Theme.fill
    border.width: edit.activeFocus ? 1.5 : 0
    border.color: Theme.accent

    TextEdit {
        id: edit

        x: 14
        y: 13
        width: parent.width - 28
        height: 22
        clip: true
        wrapMode: TextEdit.NoWrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        renderType: Theme.textRendering
        Accessible.name: qsTr("New event, write it as you would say it")
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                event.accepted = true;
                box.submit();
            } else if (event.key === Qt.Key_Tab && edit.text.trim() !== "") {
                event.accepted = true;
                box.more();
            }
        }

        Text {
            width: parent.width
            visible: edit.text === ""
            text: qsTr("Coffee with Joana Friday 9:30 for 30 min #personal with meet")
            elide: Text.ElideRight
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
