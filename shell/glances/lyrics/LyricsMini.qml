// The Lyrics bubble: the quote mark and the current line, up to 420 wide.
import QtQuick
import qs.apps.spotify.lyrics
import qs.services.state
import qs.ui

// Mock .f-mini-lyrics: 13 px glyph, 7 apart, the line 13 px, max 380.
Item {
    id: mini

    // In the hub, which shows the line whatever the setting.
    property bool onPurpose: false
    readonly property bool named: onPurpose || IslaState.showPlaying

    implicitWidth: 13 + (named ? 7 + Math.max(40, Math.min(380, line.contentWidth)) : 0)
    implicitHeight: 32

    Glyph {
        id: mic

        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: Theme.accent
        text: Theme.glyph.formatQuoteOpen
    }

    LyricLine {
        id: line

        x: 20
        anchors.verticalCenter: parent.verticalCenter
        width: mini.width - x
        visible: mini.named
        live: mini.visible
        pixelSize: 13
        clipPadding: 4
    }
}
