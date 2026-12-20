pragma ComponentBehavior: Bound

// The Desk's list view: a sortable header (name, size, modified) over one row per entry.
import QtQuick
import qs.ui.scroll
import qs.apps.files.browser.list

// The Desk's list: a header that sorts on click (Name, Size, Modified) over
// one FileRow per entry. Rows carry the kind glyph only (no thumbnail
// requests, so huge folders stay light). In Recent and Trash the date
// column is when it was used or trashed.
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

    FileListHeader {
        id: header

        width: parent.width
        desk: root.desk
        sizeWidth: root.sizeWidth
        dateWidth: root.dateWidth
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

        // Empty space and the rubber band, under the rows. A row's
        // height is 40, so the band touches the rows its span crosses.
        RubberBand {
            id: rubberBand

            view: list
            desk: root.desk
            bandEnabled: root.bandEnabled
            indexesIn: (x, y, w, h) => {
                const last = root.desk.folder.entries.length - 1;
                const from = Math.max(0, Math.floor(y / 40));
                const to = Math.min(last, Math.floor((y + h) / 40));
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
    }

    Connections {
        target: root.desk.selection

        function onCurrentChanged() {
            if (root.visible && root.desk.selection.current >= 0)
                list.positionViewAtIndex(root.desk.selection.current, ListView.Contain);
        }
    }
}
