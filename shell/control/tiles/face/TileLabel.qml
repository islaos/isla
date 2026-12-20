// The Control tile's label: the glyph over the title and the state, at the tile's left.
import QtQuick
import qs.control.tiles
import qs.services.state
import qs.ui

Item {
    id: label

    property TileDef def
    property color ink
    property color quiet
    // The text runs under the chevron's column, 12 from the tile's edge.
    property real textWidth

    // CSS line boxes: the glyph's 20, the title's and state's 16.
    Glyph {
        x: 16
        y: 16
        height: 20
        size: 20
        color: label.ink
        text: label.def.glyph
    }

    // The text runs under the chevron's column (below its glyph), as
    // the concept's does, 12 from the tile's edge.
    Column {
        x: 16
        y: 36
        width: label.textWidth
        spacing: 4

        Text {
            width: parent.width
            height: 16
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: label.def.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: label.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            height: 16
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: label.def.state
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: label.quiet
            renderType: Theme.textRendering
        }
    }
}
