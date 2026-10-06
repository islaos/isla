// The calendar-tinted tile (mock .cl-tile): a glyph in `tone` on `tone` at 22% over the island's surface, 44 px radius 14 by default.
import QtQuick
import qs.services.state
import qs.ui

// The waiting room's and the choice's head (44, radius 14, glyph 22); the
// late row's danger clock (40, radius 13, glyph 20).
Rectangle {
    id: tile

    property string glyph
    property color tone
    property real size: 44
    property real glyphSize: 22

    implicitWidth: size
    implicitHeight: size
    radius: size === 44 ? 14 : 13
    color: Theme.mix(Theme.sheet, tone, 0.22)

    Glyph {
        anchors.centerIn: parent
        size: tile.glyphSize
        color: Theme.mix(tile.tone, Theme.ink, 0.4)
        text: tile.glyph
    }
}
