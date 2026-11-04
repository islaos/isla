pragma ComponentBehavior: Bound

// The Desk's grid view: thumbnail tiles with names, stretched to fill each row, folders taking drops.
import QtQuick
import qs.apps.files.cloud
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui.scroll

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
            indexesIn: (x, y, w, h) => {
                const n = root.desk.folder.entries.length;
                const cw = grid.cellWidth;
                const ch = grid.cellHeight;
                const cols = root.columns;
                const hits = [];
                const r1 = Math.floor((y + h) / ch);
                const c1 = Math.min(cols - 1, Math.floor((x + w) / cw));
                for (let r = Math.max(0, Math.floor(y / ch)); r <= r1; r++) {
                    for (let c = Math.max(0, Math.floor(x / cw)); c <= c1; c++) {
                        const i = r * cols + c;
                        const tx = c * cw + 6;
                        const ty = r * ch + 4;
                        if (i < n && x < tx + cw - 12 && x + w > tx && y < ty + ch - 4 && y + h > ty)
                            hits.push(i);
                    }
                }
                return hits;
            }
        }

        delegate: Item {
            id: cell

            required property int index
            readonly property var entry: root.desk.folder.at(index)
            readonly property bool selected: root.desk.selection.paths[entry.path] === true
            readonly property bool current: root.desk.selection.current === index
            readonly property bool renaming: root.desk.rename.path === entry.path
            // Demo mode: a trashed item counts where it came from.
            readonly property bool veiled: !Demo.reveals(entry.origin || entry.path)

            width: grid.cellWidth
            height: grid.cellHeight
            opacity: root.desk.ops.isCut(entry.path) ? 0.5 : 1

            Rectangle {
                id: ring

                x: 6
                y: 4
                width: parent.width - 12
                height: width * 0.78
                radius: 14
                color: folderDrop.containsDrag ? Theme.accent : (mouse.containsMouse && !cell.selected ? Theme.hover : "transparent")
                border.width: cell.selected ? 3 : (cell.current && root.desk.contentFocused ? 1 : 0)
                border.color: cell.selected ? Theme.accent : Qt.alpha(Theme.accent, 0.7)

                FileThumb {
                    anchors.fill: parent
                    anchors.margins: 5
                    entry: cell.entry
                    radius: 10
                    glyphOnly: root.desk.folder.isDrive || root.desk.folder.isPacked
                }

                BackupMark {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    desk: root.desk
                    badge: root.desk.folder.backupBadge(cell.entry)
                    size: 16
                }
            }

            Text {
                id: label

                anchors.top: ring.bottom
                anchors.topMargin: 6
                x: 6
                width: parent.width - 12
                visible: !cell.renaming
                text: root.desk.folder.displayName(cell.entry)
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                maximumLineCount: 2
                elide: Text.ElideMiddle
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                font.weight: cell.selected ? Font.Medium : Font.Normal
                color: cell.selected ? Theme.ink : (cell.entry.hidden ? Theme.inkFaint : Theme.inkDim)
                renderType: Theme.textRendering
                layer.enabled: cell.veiled
                layer.effect: DemoBlur {}
            }

            // The thumbnail and the name: a left press in the gaps around
            // them goes to the rubber band.
            Item {
                id: tileArea

                x: ring.x
                y: ring.y
                width: ring.width
                height: label.y + label.height - y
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
                body: tileArea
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
