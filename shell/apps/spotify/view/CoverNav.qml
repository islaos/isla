// What the flying cover and the player's artist name do: open the playing album, show or artist in the browser, and where the cover sits.
import QtQuick
import qs.apps.spotify

QtObject {
    id: nav

    // The SpotifyView.
    required property var owner

    // The cover opens the album (or the show) from the player, and goes back to the player elsewhere.
    function clicked() {
        const t = Spotify.track;
        if (owner.mode !== "player" || !t) {
            owner.present("player");
            return;
        }
        const episode = t.kind === "episode";
        const uri = episode ? t.showUri : t.albumUri;
        if (uri === "")
            return;
        owner.present("browse");
        owner.browserView.openPage(episode ? "show" : "album", {
            id: uri.split(":").pop(),
            uri: uri,
            title: t.album,
            image: t.image
        });
    }

    function openArtist() {
        const t = Spotify.track;
        if (!t || t.artistUri === "")
            return;
        owner.present("browse");
        owner.browserView.openPage("artist", {
            id: t.artistUri.split(":").pop(),
            uri: t.artistUri,
            title: t.artistNames && t.artistNames.length > 0 ? t.artistNames[0] : t.artists
        });
    }

    function anchor() {
        // Nothing playing: the idle state has no cover, as in the mock.
        if (owner.mode === "player")
            return Spotify.track === null && Spotify.stateKnown ? null : {
                x: 20,
                y: 18,
                size: 72,
                r: 14
            };
        if (owner.mode === "lyrics")
            return {
                x: 20,
                y: 12,
                size: 44,
                r: 9
            };
        if (owner.mode === "browse")
            return {
                x: 18,
                y: owner.preferredHeight - 62,
                size: 44,
                r: 9
            };
        return null;
    }
}
