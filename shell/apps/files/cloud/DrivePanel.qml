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

    // What Reconnect also does, naming the waiting backups.
    function signInNote() {
        const count = waiting.length;
        if (count === 1)
            return qsTr("Opens Google's sign in page, then backs up %1.").arg(Files.tilde(waiting[0].source));
        if (count === 2)
            return qsTr("Opens Google's sign in page, then backs up both folders.");
        if (count > 2)
            return qsTr("Opens Google's sign in page, then backs up all %n folders.", "", count);
        return qsTr("Opens Google's sign in page.");
    }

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
        text: panel.signedOut ? qsTr("%1 is signed out").arg(panel.folder.driveLabel) : qsTr("You are offline")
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
        text: panel.signedOut ? qsTr("Google ended Isla's access, after a password change or when access is removed in your Google account. Your files in Drive are safe.") : qsTr("%1 lists again when the internet is back.").arg(panel.folder.driveLabel)
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    WaitingBackups {
        width: parent.width
        backups: panel.waiting
    }

    DeskButton {
        anchors.horizontalCenter: parent.horizontalCenter
        implicitHeight: 40
        primary: true
        fontSize: 14
        glyph: panel.signedOut ? FileIcons.login : FileIcons.refresh
        text: panel.signedOut ? qsTr("Reconnect") : qsTr("Try again")
        onClicked: {
            if (panel.signedOut)
                panel.desk.overlays.drive.reconnect(panel.folder.driveRemote);
            else
                panel.desk.history.refresh();
        }
    }
    Text {
        width: parent.width
        visible: panel.signedOut
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: panel.signInNote()
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
