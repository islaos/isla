// The Spotify service's parts and what ties them together: polling holders, sign-out, the mock account switch.
import QtQuick
import Quickshell
import qs.apps.spotify.service
import qs.apps.spotify.service.lyrics
import qs.apps.spotify.service.queue
import qs.apps.spotify.service.playback
import qs.apps.spotify.service.auth

// Spotify.qml (the singleton) is the one interface the views use and
// forwards to the parts built here, each of which owns one area.
Scope {
    id: root

    // ISLA_SPOTIFY_MOCK=1 swaps the network for dev/mock-backend.js.
    property bool mock: false

    // Every surface that shows Spotify data holds polling while on screen
    // (kit/ActiveHold); `active` is true while at least one holder is in and
    // Spotify is on (Island settings). A count, not Bindings on `active`:
    // stacked Bindings restore stale values and drop each other.
    property var _holders: []
    readonly property bool active: _holders.length > 0 && auth.enabled
    readonly property bool ready: auth.ready

    readonly property alias auth: auth
    readonly property alias api: api
    readonly property alias playback: playback
    readonly property alias commands: commands
    readonly property alias queueArea: queueArea
    readonly property alias controls: controls
    readonly property alias library: library
    readonly property alias lyricsService: lyricsService
    property alias mockAuth: auth.mockAuth
    property alias mockLatency: api.mockLatency
    property alias mockAuthReason: auth.authReason
    property alias mockAuthError: auth.authError

    // A play found no device online: the view opens the device drawer.
    signal deviceNeeded

    // `owner`: any object or string; holding twice counts once.
    function hold(owner) {
        if (_holders.indexOf(owner) < 0)
            _holders = _holders.concat([owner]);
    }

    function release(owner) {
        if (_holders.indexOf(owner) >= 0)
            _holders = _holders.filter(o => o !== owner);
    }

    function logout() {
        auth.logout();
        if (mock)
            return;
        library.me = null;
        playback.applyState(null);
    }

    // Harness hook: switch the mock account situation (a name, or a JSON
    // patch of store fields, see dev/mock/state/player-state.js) and refetch the
    // state and the liked flag; `forget` drops what the client knew, as at
    // startup (the connecting state).
    function setMockScenario(name, forget) {
        api.setMockScenario(name);
        if (forget) {
            playback.track = null;
            playback.stateKnown = false;
        }
        playback.fetchState();
        playback.checkLiked();
    }

    onReadyChanged: {
        if (ready) {
            library.fetchMe();
            if (active)
                playback.fetchState();
        }
    }
    onActiveChanged: {
        if (active) {
            auth.reloadConfig();
            library.fetchMe();
            playback.fetchState();
        }
    }

    SpotifyAuth {
        id: auth

        mock: root.mock
    }

    SpotifyApi {
        id: api

        auth: auth
        mock: root.mock
    }

    PlaybackState {
        id: playback

        api: api
        active: root.active
        ready: root.ready
    }


    PlayerCommands {
        id: commands

        api: api
        playback: playback
        deviceName: auth.deviceName
        onDeviceNeeded: root.deviceNeeded()
    }

    QueueDevices {
        id: queueArea

        auth: auth
        library: library
        commands: commands
    }

    PlayerControls {
        id: controls

        api: api
        auth: auth
        playback: playback
        commands: commands
    }

    SpotifyLibrary {
        id: library

        api: api
        ready: root.ready
    }

    LyricsService {
        id: lyricsService

        track: playback.track
        playback: playback
        api: api
        mock: root.mock
        active: root.active
    }
}
