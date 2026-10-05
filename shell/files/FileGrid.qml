import QtQuick
import qs.services

// The Desk's grid: thumbnail tiles (FileThumb asks the core for thumbnails
// of images, videos and PDFs as tiles scroll into view) with the name under
// them on up to two lines. Cells stretch to fill the row so the grid never
// leaves a ragged gap on the right. Folder tiles take drops.
Item {
    id: root

    required property var desk
    // The chosen view. The other one keeps no delegates, so it neither
    // asks for thumbnails nor opens a second rename field.
    property bool active: true
    readonly property alias view: grid
    readonly property int columns: Math.max(1, Math.floor(grid.width / 138))

    GridView {
        id: grid

        anchors.fill: parent
        anchors.topMargin: 4
        clip: true
        model: root.active ? root.desk.folder.entries : []
        cellWidth: Math.floor(width / root.columns)
        cellHeight: 156
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        keyNavigationEnabled: false
        cacheBuffer: 300

        MouseArea {
            z: -1
            width: grid.width
            height: Math.max(grid.height, grid.contentHeight)
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: mouse => {
                root.desk.focusContent();
                root.desk.clearSelection();
                if (mouse.button === Qt.RightButton) {
                    const pos = mapToItem(root.desk, mouse.x, mouse.y);
                    root.desk.openFolderMenu(pos.x, pos.y);
                }
            }
        }

        delegate: Item {
            id: cell

            required property var modelData
            required property int index
            readonly property var entry: modelData
            readonly property bool selected: root.desk.selection[entry.path] === true
            readonly property bool current: root.desk.current === index
            readonly property bool renaming: root.desk.renaming === entry.path

            width: grid.cellWidth
            height: grid.cellHeight
            opacity: root.desk.isCut(entry.path) ? 0.5 : 1

            Rectangle {
                id: ring

                x: 6
                y: 4
                width: parent.width - 12
                height: width * 0.78
                radius: 14
                color: folderDrop.containsDrag ? Theme.accent : (mouse.containsMouse && !cell.selected ? Qt.alpha(Theme.ink, 0.05) : "transparent")
                border.width: cell.selected ? 3 : (cell.current && root.desk.contentFocused ? 1 : 0)
                border.color: cell.selected ? Theme.accent : Qt.alpha(Theme.accent, 0.7)

                FileThumb {
                    anchors.fill: parent
                    anchors.margins: 5
                    entry: cell.entry
                    radius: 10
                }
            }

            Text {
                anchors.top: ring.bottom
                anchors.topMargin: 6
                x: 6
                width: parent.width - 12
                visible: !cell.renaming
                text: cell.entry.name
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 2
                elide: Text.ElideMiddle
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: cell.selected ? Font.Medium : Font.Normal
                color: cell.selected ? Theme.ink : (cell.entry.hidden ? Theme.inkFaint : Theme.inkDim)
                renderType: Text.NativeRendering
            }

            Loader {
                active: cell.renaming && root.visible
                anchors.top: ring.bottom
                anchors.topMargin: 4
                x: 2
                width: parent.width - 4
                height: 26

                sourceComponent: RenameField {
                    name: cell.entry.name
                    fontSize: 12
                    alignment: TextInput.AlignHCenter
                    onCommit: text => root.desk.commitRename(cell.entry.path, text)
                    onCancel: root.desk.cancelRename()
                }
            }

            ItemMouse {
                id: mouse

                anchors.fill: parent
                enabled: !cell.renaming
                desk: root.desk
                index: cell.index
            }

            DropArea {
                id: folderDrop

                anchors.fill: parent
                keys: ["isla-files"]
                enabled: cell.entry.dir && !root.desk.folder.isTrash && root.desk.dragPaths.indexOf(cell.entry.path) < 0
                onDropped: drag => {
                    root.desk.dropOn(cell.entry.path);
                    drag.accept();
                }
            }
        }
    }

    Connections {
        target: root.desk

        function onCurrentChanged() {
            if (root.visible && root.desk.current >= 0)
                grid.positionViewAtIndex(root.desk.current, GridView.Contain);
        }
    }
}
