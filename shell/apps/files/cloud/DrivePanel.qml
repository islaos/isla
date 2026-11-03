pragma ComponentBehavior: Bound

// What a Drive folder shows when it cannot be listed: the account signed out (its waiting backups, Reconnect) or offline (Try again).
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// The Desk's content on a Drive folder whose `list` failed with
// drive:signedOut or drive:offline. Signed out: Google ended Isla's
// access; the folders of this computer backed up to the account wait,
// each with its last backup, and Reconnect signs in again (the sheet
// then backs them up). Offline: Try again lists the folder again.
Column {
    id: panel

    required property var desk
    readonly property var folder: desk.folder
    readonly property bool signedOut: folder.driveError === "signedOut"
    readonly property var waiting: signedOut ? Files.drive.backups.filter(b => b.remote === folder.driveRemote) : []

    width: Math.min(parent.width - 40, 420)
    spacing: 12

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 72
        height: 72
        radius: 22
        color: panel.signedOut ? Theme.dangerTint : Theme.fill

        Glyph {
            anchors.centerIn: parent
            text: panel.signedOut ? FileIcons.key : FileIcons.wifiOff
            size: 38
            color: panel.signedOut ? Theme.danger : Theme.inkDim
        }
    }
    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: panel.signedOut ? panel.folder.driveLabel + " is signed out" : "You are offline"
        font.family: Theme.font
        font.pixelSize: Theme.fs(20)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        lineHeight: 1.3
        text: panel.signedOut ? "Google ended Isla's access, after a password change or when access is removed in your Google account. Your files in Drive are safe." : panel.folder.driveLabel + " lists again when the internet is back."
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    // The backups that wait for the account.
    Rectangle {
        width: parent.width
        height: waitList.implicitHeight + 12
        visible: panel.waiting.length > 0
        radius: 14
        color: Theme.raised

        Column {
            id: waitList

            x: 6
            y: 6
            width: parent.width - 12

            Repeater {
                model: panel.waiting

                Item {
                    id: line

                    required property var modelData
                    readonly property real last: modelData.status ? modelData.status.lastSuccess || 0 : 0

                    width: waitList.width
                    height: 28

                    Glyph {
                        id: glyph

                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: FileIcons.kinds.folder
                        size: 16
                        color: FileIcons.tints.folder
                    }
                    Text {
                        anchors.left: glyph.right
                        anchors.leftMargin: 8
                        anchors.right: lastText.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: Files.tilde(line.modelData.source)
                        elide: Text.ElideMiddle
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                    Text {
                        id: lastText

                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.last > 0 ? "Last backup " + Files.formatDate(line.last) : "Not backed up yet"
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(12)
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                }
            }
        }
    }

    DeskButton {
        anchors.horizontalCenter: parent.horizontalCenter
        implicitHeight: 40
        primary: true
        fontSize: 14
        glyph: panel.signedOut ? FileIcons.login : FileIcons.refresh
        text: panel.signedOut ? "Reconnect" : "Try again"
        onClicked: {
            if (panel.signedOut)
                panel.desk.overlays.openDriveReconnect(panel.folder.driveRemote);
            else
                panel.desk.history.refresh();
        }
    }
    Text {
        width: parent.width
        visible: panel.signedOut
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "Opens Google's sign in page" + (panel.waiting.length === 1 ? ", then backs up " + Files.tilde(panel.waiting[0].source) : (panel.waiting.length === 2 ? ", then backs up both folders" : (panel.waiting.length > 2 ? ", then backs up all " + panel.waiting.length + " folders" : ""))) + "."
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
