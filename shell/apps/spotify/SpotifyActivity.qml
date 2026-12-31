// The Spotify app as an island activity: the view, open on one output, plus the dev hook while the mock backend runs.
import QtQuick
import qs.pill
import qs.services.state

// Opened from IPC (toggleSpotify, Super+S) and the dock. It owns the
// keyboard while open and sits above banners (95) so typing a search is
// never interrupted.
Activity {
    id: activity

    required property string screenName

    name: "spotify" // i18n: not text
    priority: 95
    wanted: IslaState.spotifyScreen === screenName
    keyboard: true
    canKeepOpen: true
    implicitWidth: spotifyView.preferredWidth
    implicitHeight: spotifyView.preferredHeight
    radius: spotifyView.outerRadius
    onDismissRequested: IslaState.closeSpotify()

    SpotifyView {
        id: spotifyView

        anchors.fill: parent
        shown: activity.shown
        resumed: activity.shownBefore
        onClose: IslaState.closeSpotify()
    }

    // Dev only: the `spotifydev` IPC (dev/ipc) while the mock backend is
    // on; nothing loads otherwise.
    Loader {
        Component.onCompleted: {
            if (Spotify.mock)
                setSource("dev/ipc/SpotifyDevHook.qml", {
                    view: spotifyView,
                    hostName: activity.screenName
                });
        }
    }
}
