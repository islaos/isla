// A detail line: an 18 px glyph column and a body (the place with Abrir no Maps, the room, focus time, the description).
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: line

    property string glyph
    // Plain text body; put other items in `content` instead.
    property string text
    default property alias content: body.data

    implicitHeight: Math.max(19, body.implicitHeight)

    Glyph {
        x: 4
        y: 1
        width: 18
        text: line.glyph
        size: 16
        color: Theme.inkDim
    }
    Column {
        id: body

        x: 32
        width: parent.width - 36
        spacing: 6

        Text {
            visible: line.text !== ""
            width: parent.width
            text: line.text
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            lineHeight: 18
            lineHeightMode: Text.FixedHeight
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }
}
