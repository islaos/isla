// What plays, for the island: the MPRIS player or Spotify's own state, and the transport functions that drive them.

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.apps.spotify
import qs.apps.ytmusic
import qs.services.demo

// The first link of Media's chain (Media): the one source of "what plays".
// The MPRIS player is the playing one, else the last one that was, while it
// is still around and not stopped. Spotify's polled state (Spotify.qml)
// replaces it while it is fresh and about the same song; see Media.
Singleton {
    id: root

    readonly property var players: Mpris.players.values
    readonly property var playingPlayer: players.find(p => p.isPlaying) ?? null
    property var lastPlayer: null

    readonly property var player: playingPlayer ?? (lastPlayer !== null && players.includes(lastPlayer) && lastPlayer.playbackState !== MprisPlaybackState.Stopped ? lastPlayer : null)
    // The MPRIS player is spotifyd or the Spotify app.
    readonly property bool playerIsSpotify: player !== null && /(^|[^a-z])spotifyd?([^a-z]|$)/i.test([player.identity, player.desktopEntry, player.dbusName].join(" "))
    // The MPRIS player is the island's own engine playing YouTube Music's
    // page, and the name it goes by ("quickshell" would say nothing).
    readonly property bool fromYouTubeMusic: player !== null && YouTubeMusic.owns(player)
    readonly property string playerName: fromYouTubeMusic ? YouTubeMusic.appName : player !== null ? player.identity : ""

    // Spotify's state came from a poll made since polling (re)started.
    property bool spotifyFresh: false
    readonly property bool fromSpotify: spotifyFresh && Spotify.ready && Spotify.track !== null && (playerIsSpotify ? (player.trackTitle === "" || player.trackTitle === Spotify.track.title) : playingPlayer === null && Spotify.device !== null && (Spotify.isPlaying || player === null))

    readonly property bool active: player !== null || fromSpotify
    readonly property bool playing: fromSpotify ? Spotify.isPlaying : active && player.isPlaying

    readonly property string title: Demo.hidesMusic && active ? qsTrId("system.mediaSource.nowPlaying") : fromSpotify ? Spotify.track.title : active ? (player.trackTitle || playerName) : ""
    readonly property string artist: Demo.hidesMusic && active ? qsTrId("system.mediaSource.music") : fromSpotify ? Spotify.track.artists : active ? (player.trackArtist || player.trackAlbum || playerName) : ""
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

    // The media key behind the last announcement, for its badge: "next",
    // "previous", "play", "pause", or "" when the song changed by itself.
    property string keyBadge: ""
    // Asks the focused island to announce the song (its track peek).
    signal announce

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

    function badge(name) {
        keyBadge = name;
        badgeLife.restart();
    }

    Timer {
        id: badgeLife

        interval: 4000
        onTriggered: root.keyBadge = ""
    }
}
