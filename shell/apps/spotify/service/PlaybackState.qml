// Spotify playback state: the polled /me/player snapshot, the interpolated position and the liked flag.
import QtQuick
import Quickshell
import "format.js" as Format

// Polling runs only while `active` (a view is shown): playback state every
// 2 s, with the position interpolated between polls by `clock`, Isla.Playback's
// PlaybackClock, in C++ each frame (clock/NativeClock.qml). Without the
// module the position stands at the last poll, and lyrics are unavailable.
Scope {
    id: playback

    required property SpotifyApi api
    property bool active: false
    property bool ready: false

    // `track` is format.js normalizeItem() (track or episode fields) or
    // null when nothing is loaded.
    property var track: null
    property bool isPlaying: false
    property bool shuffle: false
    // off | context | track
    property string repeat: "off"
    // { id, name, type, volume, supportsVolume } of the active device.
    property var device: null
    property int volume: 0
    property bool liked: false
    property string contextUri: ""
    property bool stateKnown: false
    readonly property bool hasTrack: track !== null
    // A volume set from Isla that is not sent yet; -1 when none.
    property int pendingVolume: -1
    // Spotify has no mute: Isla sets the volume to 0 and keeps the level
    // to restore in `muteLevel`.
    property bool muted: false
    property int muteLevel: 0
    // The cover's dominant color, black without a track.
    readonly property color coverTone: tone.color

    // The position Spotify reported (ms) and when (Date.now()).
    property real progressBase: 0
    property real progressStamp: 0
    // Isla.Playback's PlaybackClock, or null when the module did not load.
    readonly property var clock: _clockType.status === Component.Ready ? _clockType.createObject(playback, {
        playback: playback
    }) : null
    // Whole seconds played and left, for the time labels.
    readonly property int elapsedSec: clock ? clock.elapsedSec : Math.floor(_polledMs / 1000)
    readonly property int remainingSec: clock ? clock.remainingSec : Math.max(0, Math.floor(((track ? track.durationMs : 0) - _polledMs) / 1000))

    readonly property real _polledMs: track ? Math.max(0, Math.min(track.durationMs, progressBase)) : 0
    readonly property Component _clockType: Qt.createComponent(Qt.resolvedUrl("clock/NativeClock.qml"), Component.PreferSynchronous, playback)
    property real _holdUntil: 0
    property bool _stateInFlight: false

    // The position now (ms), for a one-off read.
    function positionMs() {
        if (clock)
            return clock.progressMs();
        return track ? Math.max(0, Math.min(track.durationMs, progressBase + (isPlaying ? Date.now() - progressStamp : 0))) : 0;
    }

    function applyState(s) {
        stateKnown = true;
        if (!s) {
            track = null;
            isPlaying = false;
            device = null;
            contextUri = "";
            return;
        }
        const previous = track ? track.uri : "";
        track = Format.normalizeItem(s.item);
        device = Format.normalizeDevice(s.device);
        contextUri = s.context ? s.context.uri : "";
        const changed = track && track.uri !== previous;
        // Right after a command the API still reports the old state for a
        // moment; keep the optimistic values unless the track moved.
        if (Date.now() > _holdUntil || changed)
            takeFlags(s);
        if (clock)
            clock.rearm();
        if (changed)
            checkLiked();
    }

    function takeFlags(s) {
        isPlaying = s.is_playing === true;
        shuffle = s.shuffle_state === true;
        repeat = s.repeat_state || "off";
        pinPosition(s.progress_ms || 0);
        if (device && pendingVolume < 0) {
            volume = device.volume;
            // Raised elsewhere (the phone, the speaker): no longer muted.
            if (volume > 0)
                muted = false;
        }
    }

    function fetchState() {
        if (!ready || _stateInFlight || Date.now() < api.backoffUntil)
            return;
        _stateInFlight = true;
        api.request("GET", "/me/player", { query: { additional_types: "episode" } }, (status, body) => {
            playback._stateInFlight = false;
            if (status === 204 || (status === 200 && !body))
                playback.applyState(null);
            else if (status === 200)
                playback.applyState(body);
        });
    }

    function checkLiked() {
        if (!track || track.uri.indexOf("spotify:local:") === 0) {
            liked = false;
            return;
        }
        const uri = track.uri;
        api.request("GET", "/me/library/contains", { query: { uris: uri } }, (status, body) => {
            if (status === 200 && Array.isArray(body) && playback.track && playback.track.uri === uri)
                playback.liked = body[0] === true;
        });
    }

    // Sets the position as of now, as an optimistic value after a command.
    function pinPosition(ms) {
        progressBase = ms;
        progressStamp = Date.now();
    }

    // Keeps optimistic values over the stale state the API reports for a
    // moment after a command, and refetches shortly.
    function hold() {
        _holdUntil = Date.now() + 1600;
        refetch.restart();
    }

    function refetchSoon() {
        refetch.restart();
    }

    CoverTone {
        id: tone

        image: playback.track ? playback.track.thumb : ""
    }

    Timer {
        interval: 2000
        repeat: true
        running: playback.active && playback.ready
        onTriggered: playback.fetchState()
    }

    Timer {
        id: refetch

        interval: 450
        onTriggered: playback.fetchState()
    }

    // Asks for the next track's state as soon as the current one should
    // have ended (once per state). Offline the clock stops at the last
    // known position; the next answer pins it again.
    Connections {
        target: playback.clock
        ignoreUnknownSignals: true

        function onEnded() {
            refetch.restart();
        }
    }

    Component.onCompleted: {
        if (!clock)
            console.warn("isla: Spotify's position moves only at each poll, and its lyrics are unavailable (Isla.Playback did not load): " + _clockType.errorString().trim());
    }
}
