// A row of the event form: a 22 px glyph (or colour dot) column, 8 px, then the content.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: row

    property string glyph
    property color dot: "transparent"
    // The glyph's top; -1 centres it on the row.
    property real glyphTop: -1
    default property alias content: slot.data

    implicitHeight: Math.max(30, slot.childrenRect.height)

    Glyph {
        visible: row.glyph !== ""
        width: 22
        y: row.glyphTop >= 0 ? row.glyphTop : (row.height - height) / 2
        text: row.glyph
        size: 17
        color: Theme.inkDim
    }
    Rectangle {
        visible: row.dot.a > 0
        x: 5
        y: (row.height - height) / 2
        width: 12
        height: 12
        radius: 6
        color: row.dot
    }
    Item {
        id: slot

        x: 30
        width: parent.width - 30
        height: parent.height
    }
}
