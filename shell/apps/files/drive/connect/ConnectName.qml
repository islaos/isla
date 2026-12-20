pragma ComponentBehavior: Bound

// The name box of ConnectSheet: the account's avatar and the text it is called in Files.
import QtQuick
import qs.services.state
import qs.apps.files.drive
import qs.ui

Rectangle {
    id: box

    property alias text: field.text
    // Whether the name is fixed (every phase after "name").
    property bool locked: false
    property string remote: ""

    // Selects the whole name and gives the box the keyboard.
    function focusAll() {
        field.forceActiveFocus();
        field.selectAll();
    }

    height: 40
    radius: 12
    color: Theme.input
    border.width: field.activeFocus ? 1 : 0
    border.color: Theme.accent

    Avatar {
        id: avatar

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        label: field.text
        remote: box.remote
    }
    TextInput {
        id: field

        anchors.left: avatar.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        readOnly: box.locked
        maximumLength: 40
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.ink
        selectionColor: Theme.accent
        selectedTextColor: Theme.inkOnAccent
        selectByMouse: true
        renderType: Theme.textRendering
    }
}
