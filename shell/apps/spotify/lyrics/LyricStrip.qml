// The player's lyric strip: the current line under the header. Stub until the lyrics area lands.
import QtQuick

// Contract: 556 x 32. `available` says whether the player
// makes room for it (synced lyrics and the lyricStrip setting on);
// `previewMs` (>= 0 while the scrubber is dragged) shows that moment's line
// dimmed; a click asks for the lyrics view.
Item {
    id: strip

    readonly property bool available: false
    property real previewMs: -1

    signal openLyrics

    implicitWidth: 556
    implicitHeight: 32
}
