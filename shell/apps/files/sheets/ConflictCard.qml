// One side of a name conflict: thumbnail, a title and the size and date of the file.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import "../../../services/i18n/fill.js" as Fill

// A card showing `entry` (a stat of the existing or the incoming file)
// under `title`: "Folder" or its size, then "modified" and its date.
Rectangle {
    id: card

    property string title: ""
    property var entry: null

    height: 60
    radius: 14
    color: Theme.fill

    FileThumb {
        id: thumb

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        entry: card.entry
    }
    Column {
        anchors.left: thumb.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            text: card.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: card.entry ? Fill.fill(qsTrId("files.conflictCard.modified"), [card.entry.dir ? qsTrId("files.conflictCard.folder") : Files.formatSize(card.entry.size), Files.formatDate(card.entry.mtime)]) : ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
}
