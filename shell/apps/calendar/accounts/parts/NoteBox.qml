// An inset note (mock .cx-note, .cx-merged): a glyph and wrapped 12 px text on a soft fill.
import QtQuick
import qs.services.state
import qs.ui

// `glyphColor` tints the glyph (yellow for a warning, the accent for the
// merged note); `face` and `pad` follow the variant.
Rectangle {
    id: note

    property string glyph
    property string text
    property color glyphColor: Theme.inkFaint
    property color face: Theme.fill
    property real glyphSize: 14
    property real padX: 12
    property real padY: 10

    implicitWidth: 376
    implicitHeight: body.implicitHeight + 2 * padY
    radius: 14
    color: face

    Glyph {
        id: icon

        x: note.padX
        y: note.padY + 1
        text: note.glyph
        size: note.glyphSize
        color: note.glyphColor
    }
    BodyText {
        id: body

        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: note.padX
        y: note.padY
        size: 12
        line: 16
        text: note.text
    }
}
