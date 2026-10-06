// One rolling lyric line for any surface (panel media card, later glances and bubbles). Stub until the lyrics area lands.
import QtQuick

// Contract: shows Spotify's current line, rolling up on
// each change; `available` is false when there is nothing synced to show.
// `live` holds Spotify.active (polling) while the line is on screen.
Item {
    id: line

    property bool live: false
    property real pixelSize: 13
    readonly property bool available: false
}
