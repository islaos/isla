// The empty-state copy of each browser page: a glyph, a title and a hint.
.pragma library

const COPY = {
    home: {
        glyph: "history",
        title: QT_TRID_NOOP("spotify.empty.nothingHereYet"),
        text: QT_TRID_NOOP("spotify.empty.playSomethingInSpotifyAnd"),
    },
    search: {
        glyph: "noResults",
        title: QT_TRID_NOOP("spotify.empty.noResultsFor"),
        text: QT_TRID_NOOP("spotify.empty.checkTheSpellingOrTry"),
    },
    playlists: {
        glyph: "playlist",
        title: QT_TRID_NOOP("spotify.empty.noPlaylistsYet"),
        text: QT_TRID_NOOP("spotify.empty.playlistsYouMakeOrFollow"),
    },
    albums: {
        glyph: "album",
        title: QT_TRID_NOOP("spotify.empty.noSavedAlbumsYet"),
        text: QT_TRID_NOOP("spotify.empty.albumsYouSaveInSpotify"),
    },
    artists: {
        glyph: "artist",
        title: QT_TRID_NOOP("spotify.empty.youDontFollowAnyArtists"),
        text: QT_TRID_NOOP("spotify.empty.artistsYouFollowInSpotify"),
    },
    liked: {
        glyph: "heartOutline",
        title: QT_TRID_NOOP("spotify.empty.noLikedSongsYet"),
        text: QT_TRID_NOOP("spotify.empty.tapTheHeartNextTo"),
    },
    recent: {
        glyph: "history",
        title: QT_TRID_NOOP("spotify.empty.nothingPlayedYet"),
        text: QT_TRID_NOOP("spotify.empty.whatYouPlayInSpotify"),
    },
    queue: {
        glyph: "queue",
        title: QT_TRID_NOOP("spotify.empty.theQueueIsEmpty"),
        text: QT_TRID_NOOP("spotify.empty.playSomethingOrPressShift"),
    },
    playlist: {
        glyph: "playlist",
        title: QT_TRID_NOOP("spotify.empty.thisPlaylistIsEmpty"),
        text: QT_TRID_NOOP("spotify.empty.addSongsToItIn"),
    },
    album: {
        glyph: "album",
        title: QT_TRID_NOOP("spotify.empty.thisAlbumHasNoPlayable"),
        text: QT_TRID_NOOP("spotify.empty.spotifyMayNotOfferIt"),
    },
    artist: {
        glyph: "artist",
        title: QT_TRID_NOOP("spotify.empty.noAlbumsFromThisArtist"),
        text: QT_TRID_NOOP("spotify.empty.tryPlayingTheArtistFrom"),
    },
    show: {
        glyph: "podcast",
        title: QT_TRID_NOOP("spotify.empty.noEpisodesYet"),
        text: QT_TRID_NOOP("spotify.empty.newEpisodesOfThisPodcast"),
    },
};

// A playlist shows it only when Spotify says it is empty (an unreadable one
// shows its note instead).
function emptyOf(page, query) {
    if (!page || (page.kind === "playlist" && !page.empty)) return null;
    const copy = COPY[page.kind];
    if (!copy) return null;
    const title = page.kind === "search" ? qsTrId(copy.title).arg(query) : qsTrId(copy.title);
    return { glyph: copy.glyph, title: title, text: qsTrId(copy.text) };
}
