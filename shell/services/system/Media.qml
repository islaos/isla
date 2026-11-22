pragma Singleton

// What plays, for the island: Spotify's own state when Spotify plays (here or over Connect), else the MPRIS player (YouTube Music's page among them).

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.apps.spotify
import qs.apps.ytmusic
import qs.services.demo

// The one source of "what plays" for the pill, the track peek and the panel
// card. The MPRIS player is the playing one, else the last one that was,
// while it is still around and not stopped. Spotify's polled state
// (Spotify.qml) replaces it while it is fresh and about the same song: the
// MPRIS player is spotifyd or the Spotify app showing that title, or no MPRIS
// player plays while Spotify has a device (Connect on a phone or a speaker,
// which MPRIS here never sees; the mock backend in the sandbox). Spotify
// polls only while held, so a surface that shows this data holds it while on
// screen (`ActiveHold { when: shown }` from qs.apps.spotify.kit); otherwise
// everything reads MPRIS, as before. Demo mode with "Hide music too"
// (Demo.hidesMusic) names no song, artist, cover, lyrics or device.
Singleton {
    id: root

    readonly property var players: Mpris.players.values
    readonly property var playingPlayer: players.find(p => p.isPlaying) ?? null
    property var lastPlayer: null

    readonly property var player: playingPlayer
        ?? (lastPlayer !== null && players.includes(lastPlayer) && lastPlayer.playbackState !== MprisPlaybackState.Stopped ? lastPlayer : null)
    // The MPRIS player is spotifyd or the Spotify app.
    readonly property bool playerIsSpotify: player !== null && /(^|[^a-z])spotifyd?([^a-z]|$)/i.test([player.identity, player.desktopEntry, player.dbusName].join(" "))
    // The MPRIS player is the island's own engine playing YouTube Music's
    // page, and the name it goes by ("quickshell" would say nothing).
    readonly property bool fromYouTubeMusic: player !== null && YouTubeMusic.owns(player)
    readonly property string playerName: fromYouTubeMusic ? YouTubeMusic.appName : player !== null ? player.identity : ""

    // Spotify's state came from a poll made since polling (re)started.
    property bool spotifyFresh: false
    readonly property bool fromSpotify: spotifyFresh && Spotify.ready && Spotify.track !== null
        && (playerIsSpotify
            ? (player.trackTitle === "" || player.trackTitle === Spotify.track.title)
            : playingPlayer === null && Spotify.device !== null && (Spotify.isPlaying || player === null))

    readonly property bool active: player !== null || fromSpotify
    readonly property bool playing: fromSpotify ? Spotify.isPlaying : active && player.isPlaying

    readonly property string title: Demo.hidesMusic && active ? "Now playing" : fromSpotify ? Spotify.track.title : active ? (player.trackTitle || playerName) : ""
    readonly property string artist: Demo.hidesMusic && active ? "Music" : fromSpotify ? Spotify.track.artists : active ? (player.trackArtist || player.trackAlbum || playerName) : ""
    readonly property string art: Demo.hidesMusic ? "" : fromSpotify ? Spotify.track.image : active ? (player.trackArtUrl || "") : ""
    // Seconds.
    readonly property real length: fromSpotify ? Spotify.track.durationMs / 1000 : active && player.lengthSupported ? player.length : 0
    // Spotify's position in whole seconds (its bars follow the clock in
    // C++, MediaSeekBar); MPRIS positions are read with mprisPosition()
    // since they do not notify.
    readonly property real spotifyPosition: fromSpotify ? Spotify.elapsedSec : 0
    readonly property bool canSeek: length > 0 && (fromSpotify || player.canSeek)
    readonly property bool canGoNext: fromSpotify || (active && player.canGoNext)
    readonly property bool canGoPrevious: fromSpotify || (active && player.canGoPrevious)
    // A music app (spotifyd, Spotify, Spotifast, YouTube Music), as
    // opposed to a browser or video player; only these get the track
    // announcement.
    readonly property bool isMusic: fromSpotify || fromYouTubeMusic || (player !== null && /spotif/i.test([player.identity, player.desktopEntry, player.dbusName].join(" ")))

    // Spotify only (false or empty for MPRIS).
    readonly property bool liked: fromSpotify && Spotify.liked
    readonly property bool canLike: fromSpotify && Spotify.track.uri.indexOf("spotify:track:") === 0
    readonly property string deviceName: fromSpotify && Spotify.device !== null && !Demo.hidesMusic ? Spotify.device.name : ""
    // Playing on another Connect device (a phone, a speaker), not this one.
    readonly property bool remote: deviceName !== "" && !Spotify.deviceIsHere
    readonly property bool lyricsAvailable: fromSpotify && !Demo.hidesMusic && (Spotify.lyrics.state === "word" || Spotify.lyrics.state === "synced")
    readonly property color coverTone: fromSpotify ? Spotify.coverTone : "#000000"

    // The media key behind the last announcement, for its badge: "next",
    // "previous", "play", "pause", or "" when the song changed by itself.
    property string keyBadge: ""
    // Asks the focused island to announce the song (its track peek).
    signal announce

    property string _seenUri: ""
    property string _pendingKey: ""

    onPlayingPlayerChanged: {
        if (playingPlayer !== null)
            lastPlayer = playingPlayer;
    }

    // MPRIS: a new title on a playing music player.
    readonly property string _mprisTitle: player !== null ? player.trackTitle : ""
    on_MprisTitleChanged: {
        if (player !== null && player.isPlaying && _mprisTitle !== "" && (fromYouTubeMusic || /spotif/i.test([player.identity, player.desktopEntry, player.dbusName].join(" "))))
            announce();
    }

    function togglePlaying() {
        if (fromSpotify)
            Spotify.togglePlay();
        else if (active && player.canTogglePlaying)
            player.togglePlaying();
    }

    function next() {
        if (fromSpotify)
            Spotify.next();
        else if (active && player.canGoNext)
            player.next();
    }

    function previous() {
        if (fromSpotify)
            Spotify.previous();
        else if (active && player.canGoPrevious)
            player.previous();
    }

    // Absolute seek, in seconds.
    function seekTo(seconds) {
        if (!canSeek)
            return;
        const at = Math.max(0, Math.min(length, seconds));
        if (fromSpotify)
            Spotify.seek(at * 1000);
        else
            player.position = at;
    }

    function toggleLike() {
        if (canLike)
            Spotify.toggleLike();
    }

    // The MPRIS player's position now, in seconds.
    function mprisPosition() {
        if (player === null)
            return 0;
        player.positionChanged();
        return player.position;
    }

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
            return "unsupported";
        if (keysToSpotify()) {
            Spotify.hold(keyHold);
            keyHold.restart();
            if (spotifyFresh)
                spotifyKey(action);
            else
                _pendingKey = action;
            return "spotify";
        }
        if (player === null)
            return "none";
        mprisKey(action);
        return "mpris";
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

    function badge(name) {
        keyBadge = name;
        badgeLife.restart();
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

    Timer {
        id: badgeLife

        interval: 4000
        onTriggered: root.keyBadge = ""
    }
}
