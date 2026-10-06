// One line of an Agenda row's peek: a 14 px glyph in a 14 px box, then its content, at least 18 tall.
import QtQuick
import QtQuick.Layouts
import qs.services.state
import qs.ui

// Children follow the glyph with an 8 px gap (`spacing`); without a glyph
// the first child takes its place (the RSVP line's account mark).
RowLayout {
    id: line

    property string glyph
    property color glyphColor: Theme.inkDim

    width: parent ? parent.width : 0
    spacing: 8

    Glyph {
        visible: line.glyph !== ""
        Layout.preferredWidth: 14
        Layout.preferredHeight: 18
        size: 14
        color: line.glyphColor
        text: line.glyph
    }
}
