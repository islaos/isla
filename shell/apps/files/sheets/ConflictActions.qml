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
        text: qsTrId("files.conflictActions.cancel")
        quiet: true
        onClicked: bar.answered("cancel")
    }
    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        DeskButton {
            text: qsTrId("files.conflictActions.skip")
            onClicked: bar.answered("skip")
        }
        DeskButton {
            text: qsTrId("files.conflictActions.keepBoth")
            onClicked: bar.answered("rename")
        }
        DeskButton {
            text: qsTrId("files.conflictActions.replace")
            primary: true
            onClicked: bar.answered("replace")
        }
    }
}
