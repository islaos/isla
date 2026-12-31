pragma ComponentBehavior: Bound

// The button row of ConnectSheet: Open browser again, Cancel or Done, Continue.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets

Item {
    id: bar

    // The ConnectSheet whose phase and actions the buttons follow.
    required property var sheet
    // The name typed so far.
    property string name: ""

    height: 42

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        spacing: 8

        DeskButton {
            visible: bar.sheet.phase === "waiting" || bar.sheet.phase === "failed"
            available: !bar.sheet.restarting
            text: bar.sheet.phase === "failed" ? qsTr("Try again") : qsTr("Open browser again")
            glyph: FileIcons.web
            onClicked: bar.sheet.restart()
        }
        DeskButton {
            text: bar.sheet.phase === "done" ? qsTr("Done") : (bar.sheet.phase === "failed" ? qsTr("Close") : qsTr("Cancel"))
            primary: bar.sheet.phase === "done"
            onClicked: bar.sheet.close()
        }
        DeskButton {
            visible: bar.sheet.phase === "name"
            available: bar.name.trim() !== ""
            text: qsTr("Continue in your browser")
            primary: true
            onClicked: bar.sheet.start()
        }
    }
}
