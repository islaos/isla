// The size and date columns of a list row, aligned to the header's columns.
import QtQuick
import qs.apps.files

Item {
    id: cells

    required property var folder
    required property var entry
    required property bool selected
    required property bool dropHot
    required property int sizeWidth
    required property int dateWidth
    // The size cell, so the note can end before it.
    readonly property alias sizeCell: size

    anchors.fill: parent

    RowCell {
        id: size

        anchors.right: parent.right
        anchors.rightMargin: cells.dateWidth + 28
        width: cells.sizeWidth
        dropHot: cells.dropHot
        selected: cells.selected
        text: cells.entry.dir ? (cells.entry.items >= 0 ? cells.entry.items + (cells.entry.items === 1 ? " item" : " items") : "") : Files.formatSize(cells.entry.size)
    }

    RowCell {
        anchors.right: parent.right
        anchors.rightMargin: 16
        width: cells.dateWidth
        dropHot: cells.dropHot
        selected: cells.selected
        text: Files.formatDate(cells.folder.timeOf(cells.entry))
    }
}
