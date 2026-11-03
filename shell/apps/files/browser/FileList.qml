pragma ComponentBehavior: Bound

// The Desk's list view: a sortable header (name, size, modified) over one row per entry.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui
import qs.ui.scroll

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

    function dateLabel() {
        if (root.desk.folder.isTrash)
            return "Deleted";
        if (root.desk.folder.isRecent)
            return "Used";
        return "Modified";
    }

    // A new key and its direction go in one write, so they change once
    // (SettingsFile.batch).
    function sortBy(key) {
        const again = IslaState.filesSort === key;
        IslaState.file.batch(() => {
            IslaState.setFilesPref("filesSort", key);
            IslaState.setFilesPref("filesSortDesc", again ? !IslaState.filesSortDesc : key === "modified" || key === "size");
        });
    }

    Item {
        id: header

        width: parent.width
        height: 28

        Repeater {
            model: [
                {
                    "key": "name",
                    "text": "Name"
                },
                {
                    "key": "size",
                    "text": "Size"
                },
                {
                    "key": "modified",
                    "text": root.dateLabel()
                }
            ]

            Item {
                id: column

                required property var modelData
                required property int index
                readonly property bool active: IslaState.filesSort === modelData.key

                x: index === 0 ? 0 : (index === 1 ? header.width - root.dateWidth - root.sizeWidth - 12 : header.width - root.dateWidth - 12)
                width: index === 0 ? header.width - root.dateWidth - root.sizeWidth - 12 : (index === 1 ? root.sizeWidth : root.dateWidth)
                height: header.height

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: column.index === 0 ? parent.left : undefined
                    anchors.leftMargin: 14
                    anchors.right: column.index === 0 ? undefined : parent.right
                    spacing: 3
                    layoutDirection: column.index === 0 ? Qt.LeftToRight : Qt.RightToLeft

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: column.modelData.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        color: column.active ? Theme.inkDim : Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: column.active
                        text: IslaState.filesSortDesc ? FileIcons.sortDown : FileIcons.sortUp
                        size: 12
                        color: Theme.inkDim
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sortBy(column.modelData.key)
                }
            }
        }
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
