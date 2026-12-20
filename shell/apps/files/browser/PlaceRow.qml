// One row of the Desk's places column: glyph or account letter, name, free space, trash count, eject or backup badge, and a drop target.
import QtQuick
import qs.apps.files
import qs.apps.files.browser.place
import qs.apps.files.drive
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

    signal activated
    signal menuRequested(real x, real y)

    height: showsSpace ? 44 : 34

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        radius: 10
        // The hover tint fades in 140 ms OutCubic like the shell's HoverFill; the press fill lands at once.
        Behavior on color {
            enabled: !rowMouse.pressed
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
        color: row.dropHot ? Theme.accent : (row.current ? Theme.fillHover : (rowMouse.pressed ? Theme.fillPress : (rowMouse.containsMouse ? Theme.fill : "transparent")))

        Glyph {
            id: icon

            x: 10
            width: 16
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.cloud
            text: row.connect ? FileIcons.plus : FileIcons.place(row.place.icon)
            size: 16
            color: row.dropHot ? Theme.inkOnAccent : (row.dimmed ? Theme.inkFaint : (row.connect || row.current ? Theme.accent : Theme.inkDim))
        }
        Avatar {
            anchors.centerIn: icon
            visible: row.cloud
            label: row.place.name || ""
            remote: row.place.device || ""
            size: 18
            off: row.signedOut
        }
        PlaceName {
            anchors.left: icon.right
            anchors.leftMargin: 10
            anchors.right: trailing.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            place: row.place
            current: row.current
            dropHot: row.dropHot
            signedOut: row.signedOut
            dimmed: row.dimmed
            veiled: row.veiled
            showsSpace: row.showsSpace
        }
        PlaceTrailing {
            id: trailing

            anchors.right: parent.right
            anchors.rightMargin: 8
            height: parent.height
            desk: row.desk
            place: row.place
            signedOut: row.signedOut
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

    PlaceTips {
        desk: row.desk
        place: row.place
        rowItem: row
        dropHot: row.dropHot
        hovered: rowMouse.containsMouse
    }
}
