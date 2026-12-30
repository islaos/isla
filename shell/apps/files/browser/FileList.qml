pragma ComponentBehavior: Bound

// The Desk's list view: a sortable header (name, size, modified) over one row per entry.
import QtQuick
import qs.ui.scroll
import qs.apps.files.browser.list
import "../controllers/zoom/row-size.js" as RowSize

// The Desk's list: a header that sorts on click (Name, Size, Modified) over
// one FileRow per entry. Rows show a preview of pictures, videos and PDFs,
// asked for as they scroll into view, at a size Ctrl+wheel changes. In
// Recent and Trash the date column is when it was used or trashed.
Item {
    id: root

    required property var desk
    // The chosen view. The other one keeps no delegates, so it neither
    // asks for thumbnails nor opens a second rename field.
    property bool active: true
    // Rubber-band selection from empty space; off where only one entry
    // may be chosen (single-select pickers).
    property bool bandEnabled: true
    readonly property alias view: list
    readonly property int sizeWidth: 96
    readonly property int dateWidth: 116
    readonly property int rowHeight: desk.zoom.rowHeight
    readonly property var previewBox: RowSize.box(rowHeight, width, desk.zoom.previews)

    FileListHeader {
        id: header

        width: parent.width
        desk: root.desk
        sizeWidth: root.sizeWidth
        dateWidth: root.dateWidth
        nameX: root.previewBox.w + 24
    }

    ListView {
        id: list

        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        // A count, not the entries: a JavaScript array as the model cost
        // about 13 ms more per change for 10,000 entries. Each row reads
        // its entry.
        model: root.active ? root.desk.folder.entries.length : 0
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        // The desk moves the cursor itself (selection, grid columns).
        keyNavigationEnabled: false
        cacheBuffer: 400

        // Empty space and the rubber band, under the rows. The rows
        // are all one height, so the band touches those its span
        // crosses, counted from originY (a zoom can move it off 0).
        RubberBand {
            id: rubberBand

            view: list
            desk: root.desk
            bandEnabled: root.bandEnabled
            indexesIn: (x, y, w, h) => {
                const top = y - list.originY;
                const last = root.desk.folder.entries.length - 1;
                const from = Math.max(0, Math.floor(top / root.rowHeight));
                const to = Math.min(last, Math.floor((top + h) / root.rowHeight));
                const hits = [];
                for (let i = from; i <= to; i++)
                    hits.push(i);
                return hits;
            }
        }

        delegate: FileRow {
            view: root
            band: rubberBand
        }

        EdgeScroll {}

        ListZoom {
            view: list
            zoom: root.desk.zoom
            current: root.desk.selection.current
        }
    }

    Connections {
        target: root.desk.selection

        function onCurrentChanged() {
            if (root.visible && root.desk.selection.current >= 0)
                list.positionViewAtIndex(root.desk.selection.current, ListView.Contain);
        }
    }
}
