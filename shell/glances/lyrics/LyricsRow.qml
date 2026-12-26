// The Lyrics row in the pill: the quote mark and the current line, rolling as the song goes.
import QtQuick
import qs.apps.spotify.lyrics
import qs.glances.kit
import qs.services.state
import qs.ui

// Mock .f-lyric-row: 32 tall, padding 0 14, 8 between; the line 13.5 px,
// at most 360 wide. The pill springs to each new line's width.
GlanceRow {
    id: row

    implicitWidth: 28 + 15 + (IslaState.showPlaying ? 8 + Math.max(40, Math.min(360, line.contentWidth)) : 0)
    implicitHeight: 32

    Glyph {
        id: mic

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 15
        color: Theme.accent
        text: Theme.glyph.formatQuoteOpen
    }

    LyricLine {
        id: line

        x: mic.x + 15 + 8
        anchors.verticalCenter: parent.verticalCenter
        width: row.width - x - 14
        visible: IslaState.showPlaying
        live: row.visible
        pixelSize: 13.5
        clipPadding: 4
    }
}
