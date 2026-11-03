// One row of the Desk's places column: glyph or account letter, name, free space, trash count, eject or backup badge, and a drop target.
import QtQuick
import qs.apps.files
import qs.apps.files.cloud
import qs.apps.files.drive
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

// A place in the sidebar. Drives say how full they are under the name and
// offer eject; Trash shows its count; a backed up folder wears its backup
// badge. A Google account (`cloud`) shows its letter and a badge while a
// backup to it runs, waits or it is signed out; the `connect` row (no
// account yet) explains itself on hover. A click asks the sidebar to open
// the place (`activated`), a right click on a bookmark asks for its menu
// (`menuRequested`, at a point in the Desk); files dropped on it move
// there (Shift copies), onto Trash they are trashed, onto an account they
// are copied to it once. Recent, the scanner, unmounted drives and the
// connect row take no drops. In demo mode a drive's, mount's, account's
// or bookmark's name (a label, a host) blurs; the standard places keep
// theirs.
Item {
    id: row

    required property var desk
    required property var place
    // The place on screen (the folder shown, or the scanner).
    property bool current: false
    readonly property bool cloud: place.kind === "cloud"
    readonly property bool connect: place.kind === "connect"
    readonly property bool signedOut: cloud && place.state === "signedOut"
    readonly property bool dimmed: (place.kind === "drive" || place.kind === "mount") && !place.mounted
    readonly property bool takesDrop: place.kind !== "recent" && place.kind !== "scanner" && !connect && !signedOut && !dimmed
    readonly property bool dropHot: drop.containsDrag && takesDrop
    // Drives say how full they are under the name.
    readonly property bool showsSpace: (place.kind === "drive" || place.kind === "mount") && place.mounted === true && place.total > 0
    readonly property bool veiled: (place.kind === "drive" || place.kind === "mount" || place.kind === "bookmark" || cloud) && !Demo.reveals(place.path)
    readonly property var badge: cloud ? accountBadge() : (place.path && place.path.startsWith("/") ? Files.drive.badgeFor(place.path) : null)

    signal activated
    signal menuRequested(real x, real y)

    // An account's badge: busy while a backup to it runs, waiting (Google's
    // daily limit, offline), or red when signed out.
    function accountBadge() {
        const state = signedOut ? "signedOut" : Files.drive.accountState(place.device);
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

    height: showsSpace ? 44 : 34

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        radius: 10
        color: row.dropHot ? Theme.accent : (row.current ? Theme.fillHover : (rowMouse.containsMouse ? Theme.fill : "transparent"))

        Glyph {
            id: icon

            x: 10
            width: 20
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.cloud
            text: row.connect ? FileIcons.plus : FileIcons.place(row.place.icon)
            size: 16
            color: row.dropHot ? Theme.inkOnAccent : (row.dimmed ? Theme.inkFaint : (row.connect ? Theme.accent : Theme.ink))
        }
        Avatar {
            anchors.centerIn: icon
            visible: row.cloud
            label: row.place.name || ""
            remote: row.place.device || ""
            size: 18
            off: row.signedOut
        }
        Column {
            anchors.left: icon.right
            anchors.leftMargin: 10
            anchors.right: trailing.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter

            Text {
                width: parent.width
                text: row.place.name
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: row.current ? Font.Medium : Font.Normal
                color: row.signedOut && !row.dropHot ? Theme.inkDim : icon.color
                renderType: Theme.textRendering
                layer.enabled: row.veiled
                layer.effect: DemoBlur {}
            }
            Text {
                width: parent.width
                visible: row.showsSpace
                text: row.showsSpace ? Files.formatSize(row.place.free) + " free of " + Files.formatSize(row.place.total) : ""
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: row.dropHot ? Theme.inkOnAccent : Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
        Item {
            id: trailing

            anchors.right: parent.right
            anchors.rightMargin: 8
            width: Math.max(count.implicitWidth, eject.visible ? eject.width : 0, mark.implicitWidth)
            height: parent.height

            Text {
                id: count

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: row.place.kind === "trash" && Files.trashCount > 0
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
                visible: row.place.mounted === true && (row.place.canEject === true || row.place.removable === true) && (row.place.kind === "drive" || row.place.kind === "mount")
                diameter: 24
                glyph: FileIcons.eject
                label: "Eject " + row.place.name
                z: 1
                onClicked: row.desk.ops.eject(row.place)
            }
            BackupMark {
                id: mark

                anchors.right: parent.right
                anchors.rightMargin: 2
                anchors.verticalCenter: parent.verticalCenter
                desk: row.desk
                badge: row.badge
                size: 13
            }
        }
    }

    MouseArea {
        id: rowMouse

        // Under the row's content so the eject button gets its clicks.
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: row.place.kind === "bookmark" ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const pos = rowMouse.mapToItem(row.desk, mouse.x, mouse.y);
                row.menuRequested(pos.x, pos.y);
            } else {
                row.activated();
            }
        }
    }

    DropArea {
        id: drop

        anchors.fill: parent
        keys: ["isla-files"]
        enabled: row.takesDrop
        onDropped: drag => {
            if (row.place.kind === "trash")
                row.desk.ops.trash(row.desk.dnd.paths);
            else
                row.desk.dnd.dropOn(row.place.path);
            drag.accept();
        }
    }

    // The drop label on an account, and what the connect row does.
    DeskTip {
        desk: row.desk
        target: row
        shown: row.cloud && row.dropHot
        label: true
        text: "Copy " + row.desk.dnd.paths.length + (row.desk.dnd.paths.length === 1 ? " file" : " files") + " once to " + row.place.name
        dx: row.width
        dy: -18
    }
    DeskTip {
        desk: row.desk
        target: row
        shown: row.connect && rowMouse.containsMouse
        text: "Connect Google account\nOpens Google's sign in page in your browser. The account then shows up here as a place, and you can back up any folder from its right click menu."
        dx: row.width - 2
        dy: row.height + 6
    }
}
