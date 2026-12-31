// A video tile's badge: the filmstrip glyph and "Video" (a Workshop item's: `steam` and "Workshop"), white on a 42% black pill over a picture, dim ink on the fill over the raised box.
import QtQuick
import qs.services.state
import qs.ui

// The shader badge's measures (20 tall, radius 10, 11 bold, glyph 13, 6
// in and 4 apart); `onImage` picks the look over a thumbnail.
Rectangle {
    id: badge

    property bool onImage: true
    property bool workshop: false

    width: row.implicitWidth + 14
    height: 20
    radius: 10
    color: onImage ? Qt.rgba(0, 0, 0, 0.42) : Theme.fill

    Row {
        id: row

        x: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 13
            color: badge.onImage ? "white" : Theme.inkDim
            text: badge.workshop ? Theme.glyph.steam : Theme.glyph.filmstrip
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: badge.workshop ? qsTrId("wallpaper.videoBadge.workshop") : qsTrId("wallpaper.videoBadge.video")
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            color: badge.onImage ? "white" : Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
