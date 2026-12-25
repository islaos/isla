pragma ComponentBehavior: Bound

// The Desk's grid view: thumbnail tiles with names, stretched to fill each row, folders taking drops.
import QtQuick
import qs.ui.scroll
import qs.apps.files.browser.grid
import "grid/grid-hits.js" as GridHits

// The Desk's grid: thumbnail tiles (FileThumb asks the core for thumbnails
// of images, videos and PDFs as tiles scroll into view; Drive files show
// their kind glyph) with the name under them on up to two lines, and a
// backed up folder's badge in its corner. Cells stretch to fill the row
// so the grid never leaves a ragged gap on the right. Folder tiles take
// drops.
Item {
    id: root

    required property var desk
    // The chosen view. The other one keeps no delegates, so it neither
    // asks for thumbnails nor opens a second rename field.
    property bool active: true
    // Rubber-band selection from empty space; off where only one entry
    // may be chosen (single-select pickers).
    property bool bandEnabled: true
    readonly property alias view: grid
    readonly property int columns: Math.max(1, Math.floor(grid.width / 138))

    GridView {
        id: grid

        anchors.fill: parent
        anchors.topMargin: 4
        clip: true
        // A count, not the entries: a JavaScript array as the model cost
        // about 13 ms more per change for 10,000 entries. Each tile reads
        // its entry.
        model: root.active ? root.desk.folder.entries.length : 0
        cellWidth: Math.floor(width / root.columns)
        cellHeight: 156
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        keyNavigationEnabled: false
        cacheBuffer: 300

        // Empty space and the rubber band, under the tiles. The band
        // touches a tile when it meets the cell inside its gaps.
        RubberBand {
            id: rubberBand

            view: grid
            desk: root.desk
            bandEnabled: root.bandEnabled
            indexesIn: (x, y, w, h) => GridHits.indexesIn({
                    "x": x,
                    "y": y,
                    "w": w,
                    "h": h
                }, {
                    "n": root.desk.folder.entries.length,
                    "cw": grid.cellWidth,
                    "ch": grid.cellHeight,
                    "cols": root.columns
                })
        }

        delegate: Item {
            id: cell

            required property int index
            readonly property var entry: root.desk.folder.at(index)
            readonly property bool selected: root.desk.selection.paths[entry.path] === true
            readonly property bool renaming: root.desk.rename.path === entry.path

            width: grid.cellWidth
            height: grid.cellHeight
            opacity: root.desk.ops.isCut(entry.path) ? 0.5 : 1

            GridTile {
                id: tile

                desk: root.desk
                entry: cell.entry
                selected: cell.selected
                current: root.desk.selection.current === cell.index
                renaming: cell.renaming
                dropHot: folderDrop.containsDrag
                hovered: mouse.containsMouse
                pressed: mouse.pressed
            }

            Loader {
                active: cell.renaming && root.visible
                anchors.top: tile.ring.bottom
                anchors.topMargin: 4
                x: 2
                width: parent.width - 4
                height: 26

                sourceComponent: RenameField {
                    name: cell.entry.name
                    fontSize: 12
                    alignment: TextInput.AlignHCenter
                    onCommit: text => root.desk.rename.commit(cell.entry.path, text)
                    onCancel: root.desk.rename.cancel()
                }
            }

            ItemMouse {
                id: mouse

                anchors.fill: parent
                enabled: !cell.renaming
                desk: root.desk
                index: cell.index
                band: rubberBand
                body: tile.area
            }

            DropArea {
                id: folderDrop

                anchors.fill: parent
                keys: ["isla-files"]
                enabled: cell.entry.dir && !cell.entry.packed && !root.desk.folder.isTrash && !root.desk.folder.isPacked && root.desk.dnd.paths.indexOf(cell.entry.path) < 0
                onDropped: drag => {
                    root.desk.dnd.dropOn(cell.entry.path);
                    drag.accept();
                }
            }
        }

        EdgeScroll {}
    }

    Connections {
        target: root.desk.selection

        function onCurrentChanged() {
            if (root.visible && root.desk.selection.current >= 0)
                grid.positionViewAtIndex(root.desk.selection.current, GridView.Contain);
        }
    }
}
