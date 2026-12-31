pragma ComponentBehavior: Bound

// The foot of FolderPicker: a name for a new folder, Create or Cancel, and the choose button.
import QtQuick
import qs.services.state
import qs.apps.files.widgets
import qs.ui

Item {
    id: bar

    // The FolderPicker whose folder is made or chosen.
    required property var sheet
    property alias text: newName.text

    height: 42

    Rectangle {
        anchors.left: parent.left
        anchors.right: buttons.left
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        height: 34
        radius: 17
        color: Theme.input

        TextInput {
            id: newName

            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.inkOnAccent
            selectByMouse: true
            renderType: Theme.textRendering
            Keys.onReturnPressed: event => {
                bar.sheet.make();
                event.accepted = true;
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: newName.text === ""
                text: qsTrId("files.folderFooter.newFolderName")
                font: newName.font
                color: Theme.inkFaint
            }
        }
    }

    Row {
        id: buttons

        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 8

        DeskButton {
            text: newName.text.trim() ? qsTrId("files.folderFooter.create") : qsTrId("files.folderFooter.cancel")
            onClicked: newName.text.trim() ? bar.sheet.make() : bar.sheet.open = false
        }
        DeskButton {
            text: bar.sheet.verb
            primary: true
            available: !bar.sheet.loading && bar.sheet.error === ""
            onClicked: bar.sheet.choose()
        }
    }
}
