// Holds Spotify's polling (Spotify.active) while `when` is true, for any surface that shows its data.
import QtQuick
import qs.apps.spotify

// `ActiveHold { when: view.shown }`: one holder in Spotify's count while
// `when` is true; released when it turns false and on destruction.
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
    Component.onCompleted: sync()
    Component.onDestruction: Spotify.release(holder)
}
