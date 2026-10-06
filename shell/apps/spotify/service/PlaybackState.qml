// Spotify playback state: the polled /me/player snapshot, the interpolated position and the liked flag.
import QtQuick
import Quickshell
import "format.js" as Format

// Polling runs only while `active` (a view is shown): playback state every
// 2 s, with the position interpolated between polls.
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

    property real progressBase: 0
    property real progressStamp: 0
    property real now: Date.now()
    readonly property real progressMs: track ? Math.max(0, Math.min(track.durationMs, progressBase + (isPlaying ? now - progressStamp : 0))) : 0

    property real _holdUntil: 0
    property bool _stateInFlight: false
    property bool _endFetched: false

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
        _endFetched = false;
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
        now = progressStamp;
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

    // Moves the interpolated position, and asks for the next track's state
    // as soon as the current one should have ended.
    // Offline the clock stops at the last known position; the next answer pins it again.
    FrameAnimation {
        running: playback.active && playback.isPlaying && playback.track !== null && playback.api.online
        onTriggered: {
            playback.now = Date.now();
            if (!playback._endFetched && playback.track && playback.progressMs >= playback.track.durationMs) {
                playback._endFetched = true;
                refetch.restart();
            }
        }
    }
}
