pragma ComponentBehavior: Bound

// The Desk list's header: Name, Size and Modified columns that sort on click, with the sort arrow.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

// A 28px header over the rows. Columns follow the mock: 16 from the right
// edge, 12 between. A click on a column sorts by it; a click on the sorted
// one flips the direction. In Recent and Trash the date column says when
// the file was used or trashed.
Item {
    id: header

    required property var desk
    required property int sizeWidth
    required property int dateWidth

    function dateLabel() {
        if (header.desk.folder.isTrash)
            return "Deleted";
        if (header.desk.folder.isRecent)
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

    height: 28

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.line
    }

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
                "text": header.dateLabel()
            }
        ]

        Item {
            id: column

            required property var modelData
            required property int index
            readonly property bool active: IslaState.filesSort === modelData.key

            // The mock's columns: 16 from the right edge, 12 between.
            x: index === 0 ? 0 : (index === 1 ? header.width - header.dateWidth - header.sizeWidth - 28 : header.width - header.dateWidth - 16)
            width: index === 0 ? header.width - header.dateWidth - header.sizeWidth - 28 : (index === 1 ? header.sizeWidth : header.dateWidth)
            height: header.height

            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: column.index === 0 ? parent.left : undefined
                anchors.leftMargin: 44
                anchors.right: column.index === 0 ? undefined : parent.right
                spacing: 3
                layoutDirection: column.index === 0 ? Qt.LeftToRight : Qt.RightToLeft

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: column.modelData.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    font.weight: Font.DemiBold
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
                onClicked: header.sortBy(column.modelData.key)
            }
        }
    }
}
