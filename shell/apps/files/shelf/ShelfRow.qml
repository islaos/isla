// One collected file on the shelf: thumbnail, name, origin, drag to a folder and remove.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui

// `item` is the shelf entry; dragging the row moves just that file (through
// `desk.dnd`), a double click previews it. Names and places blur in demo
// mode outside ~/Demo.
Item {
    id: row

    property var item: null
    required property var desk

    height: 54

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: rowMouse.containsMouse ? Theme.fill : "transparent"
    }

    FileThumb {
        id: thumb

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 42
        height: 42
        entry: row.item
    }
    Column {
        anchors.left: thumb.right
        anchors.leftMargin: 10
        anchors.right: remove.left
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        layer.enabled: !Demo.reveals(row.item.path)
        layer.effect: DemoBlur {}

        Text {
            width: parent.width
            text: row.item.name
            elide: Text.ElideMiddle
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: qsTrId("files.shelfRow.from").arg(row.item.from)
            elide: Text.ElideLeft
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: rowMouse

        property bool dragged: false

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        drag.target: row.desk.dragProxy
        drag.threshold: 8
        onPressed: mouse => {
            dragged = false;
            const pos = mapToItem(row.desk, mouse.x, mouse.y);
            row.desk.dragProxy.x = pos.x - 14;
            row.desk.dragProxy.y = pos.y - 14;
        }
        drag.onActiveChanged: {
            if (drag.active) {
                dragged = true;
                row.desk.dnd.start([row.item.path], true);
            }
        }
        onReleased: mouse => {
            if (row.desk.dnd.active)
                row.desk.dnd.finish(mouse.modifiers & Qt.ShiftModifier);
        }
        onDoubleClicked: row.desk.quickLookEntries([row.item], 0)
    }

    IconButton {
        id: remove

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        diameter: 26
        glyph: FileIcons.close
        label: qsTrId("files.shelfRow.removeFromShelf")
        opacity: rowMouse.containsMouse || hovered ? 1 : 0.5
        onClicked: Files.shelfRemove([row.item.path])
    }
}
