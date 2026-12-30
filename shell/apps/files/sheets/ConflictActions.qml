// The button row of the conflict sheet: Cancel on the left, Skip, Keep both and Replace on the right.
import QtQuick
import qs.apps.files.widgets

// Emits `answered` with the resolve action: cancel, skip, rename or replace.
Item {
    id: bar

    signal answered(string action)

    height: 38

    DeskButton {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("Cancel")
        quiet: true
        onClicked: bar.answered("cancel")
    }
    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        DeskButton {
            text: qsTr("Skip")
            onClicked: bar.answered("skip")
        }
        DeskButton {
            text: qsTr("Keep both")
            onClicked: bar.answered("rename")
        }
        DeskButton {
            text: qsTr("Replace")
            primary: true
            onClicked: bar.answered("replace")
        }
    }
}
