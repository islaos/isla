// The Lyrics bubble: the microphone and the current line, up to 420 wide.
import QtQuick
import qs.apps.spotify.lyrics
import qs.services.state
import qs.ui

// Mock .f-mini-lyrics: 13 px glyph, 7 apart, the line 13 px, max 380.
Item {
    id: mini

    implicitWidth: 13 + 7 + Math.max(40, Math.min(380, line.contentWidth))
    implicitHeight: 32

    Glyph {
        id: mic

        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: Theme.accent
        text: String.fromCodePoint(0xF036C)
    }

    LyricLine {
        id: line

        x: 20
        anchors.verticalCenter: parent.verticalCenter
        width: mini.width - x
        live: mini.visible
        pixelSize: 13
        clipPadding: 4
    }
}
