// An app's own tile from the Isla icon theme at a given size, or a tinted glyph tile when it has none.
import QtQuick
import qs.services.state
import qs.ui

// The ringing row's 36 px tile and the call card's 40 px badge use the
// app's icon (`source`); the meeting tiles have none and show `glyph`,
// the tone pulled toward ink, on the tone at 16% over the raised surface,
// radius 10 (mock .f-pic).
Item {
    id: tile

    property string source
    property string glyph
    property color tone: Theme.accent
    property real size: 36
    property real corner: 10
    property real glyphSize: Math.round(size * 0.55)

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        visible: tile.source === ""
        radius: tile.corner
        color: Theme.mix(Theme.raised, tile.tone, 0.16)

        Glyph {
            anchors.centerIn: parent
            size: tile.glyphSize
            color: Theme.mix(tile.tone, Theme.ink, 0.45)
            text: tile.glyph
        }
    }

    Image {
        anchors.fill: parent
        visible: tile.source !== ""
        source: tile.source
        sourceSize.width: tile.size * 2
        sourceSize.height: tile.size * 2
        smooth: true
        mipmap: true
    }
}
