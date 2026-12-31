pragma Singleton

// What plays, for the island: Spotify's own state when Spotify plays (here or over Connect), else the MPRIS player (YouTube Music's page among them).

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.apps.spotify
import qs.apps.ytmusic
import qs.services.demo
import "media"

// The one source of "what plays" for the pill, the track peek and the panel
// card (the state is in MediaSource). The MPRIS player is the playing one,
// else the last one that was, while it is still around and not stopped.
// Spotify's polled state (Spotify.qml) replaces it while it is fresh and
// about the same song: the MPRIS player is spotifyd or the Spotify app
// showing that title, or no MPRIS player plays while Spotify has a device
// (Connect on a phone or a speaker, which MPRIS here never sees; the mock
// backend in the sandbox). Spotify polls only while held, so a surface that
// shows this data holds it while on screen (`ActiveHold { when: shown }`
// from qs.apps.spotify.kit); otherwise everything reads MPRIS, as before.
// Demo mode with "Hide music too" (Demo.hidesMusic) names no song, artist,
// cover, lyrics or device. This link adds the media keys and the
// announcement of a new song.
MediaSource {
    id: root

    readonly property color coverTone: fromSpotify ? Spotify.coverTone : "#000000"

    property string _seenUri: ""
    property string _pendingKey: ""

    function formatTime(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        const m = Math.floor(s / 60);
        return m + ":" + String(s % 60).padStart(2, "0");
    }

    // Media keys (IslaIpc `isla spotify <action>`): playPause, play, pause,
    // next, previous. Spotify Connect drives them when Spotify is signed in
    // and is the player, or no other app plays (so they reach a phone that
    // MPRIS never sees); else the MPRIS player. Returns "spotify", "mpris",
    // "none" (nothing to drive) or "unsupported".
    function mediaKey(action) {
        if (["playPause", "play", "pause", "next", "previous"].indexOf(action) < 0)
            return "unsupported"; // i18n: not text
        if (keysToSpotify()) {
            Spotify.hold(keyHold);
            keyHold.restart();
            if (spotifyFresh)
                spotifyKey(action);
            else
                _pendingKey = action;
            return "spotify"; // i18n: not text
        }
        if (player === null)
            return "none"; // i18n: not text
        mprisKey(action);
        return "mpris"; // i18n: not text
    }

    function keysToSpotify() {
        if (!Spotify.ready)
            return false;
        if (fromSpotify || playerIsSpotify)
            return true;
        return playingPlayer === null && (Spotify.device !== null || player === null);
    }

    // Next and previous announce once the new song arrives; play and pause
    // announce now.
    function spotifyKey(action) {
        if (action === "next" || action === "previous") {
            badge(action);
            if (action === "next")
                Spotify.next();
            else
                Spotify.previous();
            return;
        }
        const was = Spotify.isPlaying;
        const want = action === "play" ? true : action === "pause" ? false : !was;
        if (want !== was || Spotify.track === null)
            Spotify.togglePlay();
        badge(want ? "play" : "pause");
        if (Spotify.track !== null)
            announce();
    }

    function mprisKey(action) {
        const was = player.isPlaying;
        if (action === "next" || action === "previous") {
            badge(action);
            if (action === "next")
                next();
            else
                previous();
            return;
        }
        if (action === "play" && player.canPlay)
            player.play();
        else if (action === "pause" && player.canPause)
            player.pause();
        else if (action === "playPause")
            togglePlaying();
        badge(action === "play" || (action === "playPause" && !was) ? "play" : "pause");
        if (isMusic)
            announce();
    }

    // A poll landed (or polling started long enough ago): note a new song
    // and run a media key that waited for fresh state.
    function spotifyUpdated() {
        spotifyFresh = true;
        const uri = Spotify.track !== null ? Spotify.track.uri : "";
        if (_seenUri !== "" && uri !== "" && uri !== _seenUri && (Spotify.isPlaying || keyBadge !== ""))
            announce();
        if (uri !== "")
            _seenUri = uri;
        if (_pendingKey !== "") {
            const action = _pendingKey;
            _pendingKey = "";
            spotifyKey(action);
        }
    }

    Connections {
        target: Spotify

        function onActiveChanged() {
            root.spotifyFresh = false;
            root._seenUri = "";
            if (Spotify.active)
                freshFallback.restart();
            else
                freshFallback.stop();
        }
        function onTrackChanged() {
            if (Spotify.active)
                root.spotifyUpdated();
        }
    }

    // A poll that finds nothing new emits nothing; trust the state anyway.
    Timer {
        id: freshFallback

        interval: 1200
        onTriggered: root.spotifyUpdated()
    }

    // A media key keeps Spotify polling for a moment, so its result (the new
    // song, the paused state) reaches the track peek.
    Timer {
        id: keyHold

        interval: 4000
        onTriggered: Spotify.release(keyHold)
    }
}
