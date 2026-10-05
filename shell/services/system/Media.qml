pragma Singleton

// The MPRIS player the island shows: the playing one, else the last one that played.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The one MPRIS player the island talks about: whichever is playing, else
// the last one that was, while it is still around and not stopped.
Singleton {
    id: root

    readonly property var players: Mpris.players.values
    readonly property var playingPlayer: players.find(p => p.isPlaying) ?? null
    property var lastPlayer: null

    readonly property var player: playingPlayer
        ?? (lastPlayer !== null && players.includes(lastPlayer) && lastPlayer.playbackState !== MprisPlaybackState.Stopped ? lastPlayer : null)
    readonly property bool active: player !== null
    readonly property bool playing: active && player.isPlaying

    readonly property string title: active ? (player.trackTitle || player.identity) : ""
    readonly property string artist: active ? (player.trackArtist || player.trackAlbum || player.identity) : ""
    readonly property string art: active ? (player.trackArtUrl || "") : ""
    readonly property real length: active && player.lengthSupported ? player.length : 0
    readonly property bool canSeek: active && player.canSeek && length > 0
    // A music app (spotifyd, Spotify, Spotifast), as opposed to a browser
    // or video player; only these get the track announcement.
    readonly property bool isMusic: active && /spotif/i.test([player.identity, player.desktopEntry, player.dbusName].join(" "))

    onPlayingPlayerChanged: {
        if (playingPlayer !== null)
            lastPlayer = playingPlayer;
    }

    function togglePlaying() {
        if (active && player.canTogglePlaying)
            player.togglePlaying();
    }

    function next() {
        if (active && player.canGoNext)
            player.next();
    }

    function previous() {
        if (active && player.canGoPrevious)
            player.previous();
    }

    // Absolute seek, in seconds.
    function seekTo(seconds) {
        if (canSeek)
            player.position = Math.max(0, Math.min(length, seconds));
    }

    function formatTime(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        const m = Math.floor(s / 60);
        return m + ":" + String(s % 60).padStart(2, "0");
    }
}
