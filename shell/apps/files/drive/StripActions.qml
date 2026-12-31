// The buttons on a backup strip: Stop, Back up now, Show in Drive or Browse versions, Reconnect, Review, the way back, and the menu.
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
        text: qsTrId("files.stripActions.stop")
        glyph: FileIcons.stop
        onClicked: Files.drive.stop(actions.backup.id)
    }
    DeskButton {
        visible: actions.local && actions.why === "signedOut"
        text: qsTrId("files.stripActions.reconnect")
        glyph: FileIcons.login
        primary: true
        onClicked: actions.strip.desk.overlays.drive.reconnect(actions.backup.remote)
    }
    DeskButton {
        visible: actions.local && actions.why === "tooManyDeletes"
        text: qsTrId("files.stripActions.review")
        primary: true
        onClicked: actions.strip.desk.overlays.drive.backUpNow(actions.backup)
    }
    DeskButton {
        visible: actions.local && (actions.status.state === "done" || actions.why === "error")
        text: qsTrId("files.stripActions.backUpNow")
        glyph: FileIcons.cloudUp
        onClicked: actions.strip.desk.overlays.drive.backUpNow(actions.backup)
    }
    // A packed backup has no folder in Drive: its versions open here.
    DeskButton {
        id: whereButton

        readonly property bool packed: actions.backup !== null && actions.backup.mode === "packed"

        visible: actions.local && actions.status.state === "done"
        text: whereButton.packed ? qsTrId("files.stripActions.browseVersions") : qsTrId("files.stripActions.showInDrive")
        glyph: whereButton.packed ? FileIcons.restore : FileIcons.gdrive
        onClicked: whereButton.packed ? actions.strip.desk.menus.driveMenu.browse(actions.backup) : actions.strip.desk.navigate(Words.drivePath(actions.backup.remote, actions.backup.dest))
    }
    DeskButton {
        visible: !actions.local
        text: qsTrId("files.stripActions.open").arg(Files.tilde(actions.backup ? actions.backup.source : ""))
        glyph: FileIcons.folderOpen
        onClicked: actions.strip.desk.navigate(actions.backup.source)
    }
    IconButton {
        id: more

        anchors.verticalCenter: parent.verticalCenter
        diameter: 32
        glyph: FileIcons.more
        label: qsTrId("files.stripActions.backupOptions")
        visible: actions.status.state !== "running"
        onClicked: {
            const at = more.mapToItem(actions.strip.desk, 0, more.height + 4);
            actions.strip.desk.menus.openBackupMenu(at.x, at.y, actions.backup);
        }
    }
}
