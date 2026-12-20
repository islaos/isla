// What a video tile says when it cannot play: the file-alert glyph, the cause (12 bold) and the detail (11 dim), centred above the name at its foot.
import QtQuick
import qs.ui
import qs.services.state
import qs.wallpaper.picker.tile

Column {
    id: note

    required property var why

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.verticalCenter: parent.verticalCenter
    // Centred in the room above the name at its foot.
    anchors.verticalCenterOffset: -12
    width: parent.width - 24
    spacing: 2

    Glyph {
        anchors.horizontalCenter: parent.horizontalCenter
        size: 20
        color: Theme.inkDim
        text: Theme.glyph.fileAlert
    }
    TileText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: note.why[0]
        color: Theme.ink
    }
    TileText {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: note.why[1]
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        font.pixelSize: Theme.fs(11)
        font.weight: Font.Normal
        color: Theme.inkDim
    }
}
