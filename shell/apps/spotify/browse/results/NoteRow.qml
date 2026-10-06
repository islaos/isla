// A note card in the browser list (an API limit explained): a glyph disc, a bold title and one line of text.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// 84 tall row; the card sits 6 px in from the top and 8 px from the sides.
Item {
    id: note

    property string glyph: "info"
    property string title
    property string text

    height: 84

    Rectangle {
        x: 8
        y: 6
        width: parent.width - 16
        height: content.implicitHeight + 24
        radius: 16
        color: Theme.raised

        Rectangle {
            id: disc

            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            radius: 16
            color: Theme.fillHover

            Glyph {
                anchors.centerIn: parent
                size: 16
                color: Theme.inkDim
                text: note.glyph === "lock" ? Icons.lock : Icons.info
            }
        }

        Column {
            id: content

            x: disc.x + disc.width + 12
            width: parent.width - x - 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: note.title
                font.family: Theme.font
                font.pixelSize: Theme.fs(14)
                font.weight: Font.Bold
                height: 18
                verticalAlignment: Text.AlignVCenter
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: note.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                lineHeight: Math.round(16 * Theme.text)
                lineHeightMode: Text.FixedHeight
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
