// Holds Spotify's polling (Spotify.active) while `when` is true, for any surface that shows its data.
import QtQuick
import qs.apps.spotify

// `ActiveHold { when: view.shown }`: one holder in Spotify's count while
// `when` is true; released when it turns false and on destruction. The
// first hold waits one tick: a surface created while a binding runs (a
// glance row the carousel builds) would otherwise change Spotify.active,
// and Media with it, inside that binding.
QtObject {
    id: holder

    property bool when: false

    function sync() {
        if (when)
            Spotify.hold(holder);
        else
            Spotify.release(holder);
    }

    onWhenChanged: sync()
    Component.onDestruction: Spotify.release(holder)

    // Dies with the holder, so a holder gone within the tick never holds.
    readonly property Timer first: Timer {
        interval: 0
        running: true
        onTriggered: holder.sync()
    }
}
