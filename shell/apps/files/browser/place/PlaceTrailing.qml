// The right end of a place row: the Trash count, the eject button or the backup badge.
import QtQuick
import qs.apps.files
import qs.apps.files.cloud
import qs.apps.files.widgets
import qs.services.state

Item {
    id: trailing

    required property var desk
    required property var place
    property bool signedOut: false
    readonly property bool cloud: place.kind === "cloud"
    readonly property var badge: cloud ? accountBadge() : (place.path && place.path.startsWith("/") ? Files.drive.badgeFor(place.path) : null)

    // An account's badge: busy while a backup to it runs, waiting (Google's
    // daily limit, offline), or red when signed out.
    function accountBadge() {
        const state = trailing.signedOut ? "signedOut" : Files.drive.accountState(place.device);
        const looks = {
            "running": ["cloudUp", Theme.accent],
            "signedOut": ["alertCircle", Theme.danger],
            "uploadLimit": ["timerSand", Theme.warning],
            "offline": ["wifiOff", Theme.warning]
        }[state];
        // "busy", not "running": an account shows the cloud, not a ring.
        return looks ? {
            "state": state === "running" ? "busy" : state,
            "glyph": looks[0],
            "color": looks[1],
            "tip": ""
        } : null;
    }

    width: Math.max(count.implicitWidth, eject.visible ? eject.width : 0, mark.implicitWidth)

    Text {
        id: count

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: trailing.place.kind === "trash" && Files.trashCount > 0
        text: Files.trashCount
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    IconButton {
        id: eject

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: trailing.place.mounted === true && (trailing.place.canEject === true || trailing.place.removable === true) && (trailing.place.kind === "drive" || trailing.place.kind === "mount")
        diameter: 24
        glyph: FileIcons.eject
        label: qsTrId("files.placeTrailing.eject").arg(trailing.place.name)
        z: 1
        onClicked: trailing.desk.ops.eject(trailing.place)
    }
    BackupMark {
        id: mark

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        desk: trailing.desk
        badge: trailing.badge
        size: 13
    }
}
