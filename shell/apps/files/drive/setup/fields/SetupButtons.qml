// The button row of SetupSheet: Cancel and Save, or Back up for a new backup.
import QtQuick
import qs.apps.files.widgets

Item {
    id: bar

    // The SetupSheet whose backup the buttons save.
    required property var sheet

    // Save or Back up was clicked.
    signal save

    height: 42

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 8

        DeskButton {
            text: qsTrId("files.setupButtons.cancel")
            onClicked: bar.sheet.open = false
        }
        DeskButton {
            text: bar.sheet.backupId ? qsTrId("files.setupButtons.save") : qsTrId("files.setupButtons.backUp").arg(bar.sheet.name)
            primary: true
            available: bar.sheet.remote !== "" && !bar.sheet.saving
            onClicked: bar.save()
        }
    }
}
