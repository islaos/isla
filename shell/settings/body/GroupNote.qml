// A quiet note under a group: an information mark and a dim 12 px line.
import QtQuick
import qs.services.state
import qs.ui

// Mock `GroupNote`: padding 4 12 10, 8 between the 14 px mark and the text.
Item {
    id: note

    property string text

    width: parent ? parent.width : 0
    implicitHeight: words.implicitHeight + 14

    Glyph {
        x: 12
        y: 6
        size: 14
        color: Theme.inkDim
        text: Theme.glyph.information
    }
    Text {
        id: words

        x: 34
        y: 4
        width: note.width - 46
        wrapMode: Text.WordWrap
        lineHeightMode: Text.FixedHeight
        lineHeight: Math.round(18 * Theme.text)
        text: note.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
