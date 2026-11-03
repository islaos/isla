// The buttons on a backup strip: Stop, Back up now, Show in Drive, Reconnect, Review, the way back, and the backup's menu.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import "../core/drive-words.js" as Words

Row {
    id: actions

    // The BackupStrip: its backup, state and Desk.
    required property var strip
    readonly property var backup: strip.backup
    readonly property var status: strip.status
    readonly property bool local: !strip.onDrive
    readonly property string why: status.state === "failed" ? status.reason : ""

    spacing: 8

    DeskButton {
        visible: actions.local && actions.status.state === "running"
        text: "Stop"
        glyph: FileIcons.stop
        onClicked: Files.drive.stop(actions.backup.id)
    }
    DeskButton {
        visible: actions.local && actions.why === "signedOut"
        text: "Reconnect"
        glyph: FileIcons.login
        primary: true
        onClicked: actions.strip.desk.overlays.openDriveReconnect(actions.backup.remote)
    }
    DeskButton {
        visible: actions.local && actions.why === "tooManyDeletes"
        text: "Review"
        primary: true
        onClicked: actions.strip.desk.overlays.backUpNow(actions.backup)
    }
    DeskButton {
        visible: actions.local && (actions.status.state === "done" || actions.why === "error")
        text: "Back up now"
        glyph: FileIcons.cloudUp
        onClicked: actions.strip.desk.overlays.backUpNow(actions.backup)
    }
    DeskButton {
        visible: actions.local && actions.status.state === "done"
        text: "Show in Drive"
        glyph: FileIcons.gdrive
        onClicked: actions.strip.desk.navigate(Words.drivePath(actions.backup.remote, actions.backup.dest))
    }
    DeskButton {
        visible: !actions.local
        text: "Open " + Files.tilde(actions.backup ? actions.backup.source : "")
        glyph: FileIcons.folderOpen
        onClicked: actions.strip.desk.navigate(actions.backup.source)
    }
    IconButton {
        id: more

        anchors.verticalCenter: parent.verticalCenter
        diameter: 32
        glyph: FileIcons.more
        label: "Backup options"
        visible: actions.status.state !== "running"
        onClicked: {
            const at = more.mapToItem(actions.strip.desk, 0, more.height + 4);
            actions.strip.desk.menus.openBackupMenu(at.x, at.y, actions.backup);
        }
    }
}
