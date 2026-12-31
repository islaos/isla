// Likes the playing track (Liked Songs) or episode (Your Episodes), undoing the heart when Spotify refuses.
import QtQuick
import Quickshell
import qs.apps.spotify.service

Scope {
    id: root

    required property SpotifyApi api
    required property PlaybackState playback
    required property PlayerCommands commands

    function toggle() {
        const track = playback.track;
        if (!track || track.uri.indexOf("spotify:local:") === 0)
            return;
        const want = !playback.liked;
        const episode = track.kind === "episode";
        playback.liked = want;
        api.request(want ? "PUT" : "DELETE", "/me/library", { // i18n: not text
            query: {
                uris: track.uri
            }
        }, (status, body, err) => {
            if (status >= 300) {
                playback.liked = !want;
                commands.say(err, true);
                return;
            }
            const saved = episode ? qsTrId("spotify.likeToggle.savedToYourEpisodes") : qsTrId("spotify.likeToggle.savedToLikedSongs");
            const removed = episode ? qsTrId("spotify.likeToggle.removedFromYourEpisodes") : qsTrId("spotify.likeToggle.removedFromLikedSongs");
            const glyph = episode ? (want ? "bookmark" : "bookmarkOutline") : (want ? "heart" : "heartOutline");
            commands.say(want ? saved : removed, want ? "ok" : "info", glyph, 2400);
        });
    }
}
