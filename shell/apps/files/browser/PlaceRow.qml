// One row of the Desk's places column: glyph, name, free space, trash count or eject, and a drop target.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

// A place in the sidebar. Drives say how full they are under the name and
// offer eject; Trash shows its count. A click asks the sidebar to open the
// place (`activated`), a right click on a bookmark asks for its menu
// (`menuRequested`, at a point in the Desk); files dropped on it move there
// (Shift copies), onto Trash they are trashed. Recent, the scanner and
// unmounted drives take no drops. In demo mode a drive's, mount's or
// bookmark's name (a label, a host) blurs; the standard places keep theirs.
Item {
    id: row

    required property var desk
    required property var place
    // The place on screen (the folder shown, or the scanner).
    property bool current: false
    readonly property bool dimmed: (place.kind === "drive" || place.kind === "mount") && !place.mounted
    readonly property bool takesDrop: place.kind !== "recent" && place.kind !== "scanner" && !dimmed
    // Drives say how full they are under the name.
    readonly property bool showsSpace: (place.kind === "drive" || place.kind === "mount") && place.mounted === true && place.total > 0
    readonly property bool veiled: (place.kind === "drive" || place.kind === "mount" || place.kind === "bookmark") && !Demo.reveals(place.path)

    signal activated
    signal menuRequested(real x, real y)

    height: showsSpace ? 44 : 34

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        radius: 10
        color: drop.containsDrag && row.takesDrop ? Theme.accent : (row.current ? Theme.fillHover : (rowMouse.containsMouse ? Theme.fill : "transparent"))

        Glyph {
            id: icon

            x: 10
            width: 20
            anchors.verticalCenter: parent.verticalCenter
            text: FileIcons.place(row.place.icon)
            size: 16
            color: drop.containsDrag && row.takesDrop ? Theme.inkOnAccent : (row.dimmed ? Theme.inkFaint : Theme.ink)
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
                color: icon.color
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
                color: drop.containsDrag && row.takesDrop ? Theme.inkOnAccent : Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
        Item {
            id: trailing

            anchors.right: parent.right
            anchors.rightMargin: 8
            width: Math.max(count.implicitWidth, eject.visible ? eject.width : 0)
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
}
