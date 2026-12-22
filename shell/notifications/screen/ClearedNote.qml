// The notifications screen once the history is empty: the bell and "Nothing here", with where messages wait while Do not disturb is on.
import QtQuick
import qs.services.state
import qs.ui

// HANDOFF "States", empty: 13 px `inkDim`, line height 1.5, 8 above and
// 12 at the sides, on a raised group (radius 22, padding 8).
Rectangle {
    id: note

    implicitHeight: line.implicitHeight + 8 + 8 + 16
    radius: 22
    color: Theme.raised

    Glyph {
        id: bell

        x: 20
        y: 16 + Math.round((Theme.fs(13) * 1.5 - height) / 2)
        size: 16
        color: Theme.inkDim
        text: Theme.glyph.bell
    }

    Text {
        id: line

        x: bell.x + bell.width + 8
        y: 16
        width: note.width - x - 20
        wrapMode: Text.WordWrap
        lineHeight: 1.5
        text: qsTr("Nothing here. Messages that arrive while Do not disturb is on wait in this list.")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
