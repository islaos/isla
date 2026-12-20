pragma ComponentBehavior: Bound

// One button per Google account in FolderPicker, when there is more than one.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets

Row {
    id: row

    // The remote being browsed.
    property string remote: ""

    // An account button was clicked.
    signal chosen(string device)

    visible: Files.drive.accounts.length > 1
    spacing: 8

    Repeater {
        model: Files.drive.accounts

        DeskButton {
            required property var modelData

            implicitHeight: 30
            fontSize: 12
            text: modelData.name
            primary: modelData.device === row.remote
            onClicked: row.chosen(modelData.device)
        }
    }
}
