pragma ComponentBehavior: Bound

// The Desk's list view: a sortable header (name, size, modified) over one row per entry.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.demo
import qs.services.state
import qs.ui
import qs.ui.scroll

// The Desk's list: a header that sorts on click (Name, Size, Modified) over
// one row per entry. Rows carry the kind glyph only (no thumbnail requests,
// so huge folders stay light). In Recent and Trash the parent or original
// folder follows the name and the date column is when it was used or
// trashed. Folder rows take drops.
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

        delegate: Item {
            id: row

            required property int index
            readonly property var entry: root.desk.folder.at(index)
            readonly property bool selected: root.desk.selection.paths[entry.path] === true
            readonly property bool current: root.desk.selection.current === index
            readonly property bool renaming: root.desk.rename.path === entry.path

            width: list.width
            height: 40

            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: 10
                color: folderDrop.containsDrag ? Theme.accent : (row.selected ? Theme.selected : (mouse.containsMouse ? Theme.hover : "transparent"))
                border.width: row.current && root.desk.contentFocused ? 1 : 0
                border.color: Qt.alpha(Theme.accent, 0.7)
                opacity: root.desk.ops.isCut(row.entry.path) ? 0.5 : 1

                FileThumb {
                    id: icon

                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20
                    entry: row.entry
                    glyphOnly: true
                    tile: false
                }

                Text {
                    id: name

                    anchors.left: icon.right
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, parent.width - icon.width - 36 - root.sizeWidth - root.dateWidth - (where.visible ? 60 : 0))
                    visible: !row.renaming
                    text: row.entry.name
                    elide: Text.ElideMiddle
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(14)
                    color: folderDrop.containsDrag ? Theme.inkOnAccent : (row.entry.hidden && !row.selected ? Theme.inkDim : Theme.ink)
                    renderType: Theme.textRendering
                    // Demo mode: a trashed item counts where it came from.
                    layer.enabled: !Demo.reveals(row.entry.origin || row.entry.path)
                    layer.effect: DemoBlur {}
                }

                // The glyph and the name: a left press beside them goes to
                // the rubber band.
                Item {
                    id: nameArea

                    x: 6
                    width: name.x + name.width + 8 - x
                    height: parent.height
                }

                // Where a recent file lives, or where a trashed one came from.
                Text {
                    id: where

                    anchors.left: name.right
                    anchors.leftMargin: 10
                    anchors.right: size.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !row.renaming && root.desk.folder.isVirtual
                    text: Files.tilde(root.desk.folder.isTrash ? Files.parentOf(row.entry.origin || "") : row.entry.parent)
                    elide: Text.ElideLeft
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: row.selected ? Theme.inkDim : Theme.inkFaint
                    renderType: Theme.textRendering
                    layer.enabled: !Demo.reveals(row.entry.origin || row.entry.path)
                    layer.effect: DemoBlur {}
                }

                Loader {
                    active: row.renaming && root.visible
                    anchors.left: icon.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - icon.width - 40 - root.sizeWidth - root.dateWidth
                    height: 28

                    sourceComponent: RenameField {
                        name: row.entry.name
                        onCommit: text => root.desk.rename.commit(row.entry.path, text)
                        onCancel: root.desk.rename.cancel()
                    }
                }

                Text {
                    id: size

                    anchors.right: parent.right
                    anchors.rightMargin: root.dateWidth + 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.sizeWidth
                    horizontalAlignment: Text.AlignRight
                    text: row.entry.dir ? (row.entry.items >= 0 ? row.entry.items + (row.entry.items === 1 ? " item" : " items") : "") : Files.formatSize(row.entry.size)
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: folderDrop.containsDrag ? Theme.inkOnAccent : (row.selected ? Theme.ink : Theme.inkDim)
                    renderType: Theme.textRendering
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.dateWidth
                    horizontalAlignment: Text.AlignRight
                    text: Files.formatDate(root.desk.folder.timeOf(row.entry))
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: folderDrop.containsDrag ? Theme.inkOnAccent : (row.selected ? Theme.ink : Theme.inkDim)
                    renderType: Theme.textRendering
                }
            }

            ItemMouse {
                id: mouse

                anchors.fill: parent
                enabled: !row.renaming
                desk: root.desk
                index: row.index
                band: rubberBand
                body: nameArea
            }

            DropArea {
                id: folderDrop

                anchors.fill: parent
                keys: ["isla-files"]
                enabled: row.entry.dir && !root.desk.folder.isTrash && root.desk.dnd.paths.indexOf(row.entry.path) < 0
                onDropped: drag => {
                    root.desk.dnd.dropOn(row.entry.path);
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
                list.positionViewAtIndex(root.desk.selection.current, ListView.Contain);
        }
    }
}
