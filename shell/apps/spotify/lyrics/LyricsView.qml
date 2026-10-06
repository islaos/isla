// Lyrics presentation (Ctrl+Y): the header, the following lines and their states. Stub until the lyrics area lands.
import QtQuick

// Contract: SpotifyView sizes it 580 x 388 (the island is
// 458 with the mini player), toggles `shown`, routes keys through
// handleKey() first, and listens to back().
Item {
    id: lyricsView

    property bool shown: false

    signal back

    function handleKey(event, inField) {
        return false;
    }
}
