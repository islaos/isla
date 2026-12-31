// The empty-state copy of each browser page: a glyph, a title and a hint.
.pragma library

const COPY = {
    home: {
        glyph: "history",
        title: QT_TR_NOOP("Nothing here yet"),
        text: QT_TR_NOOP("Play something in Spotify and Home fills up from your history."),
    },
    search: {
        glyph: "noResults",
        title: QT_TR_NOOP("No results for \u201c%1\u201d"),
        text: QT_TR_NOOP("Check the spelling, or try an artist or album name."),
    },
    playlists: {
        glyph: "playlist",
        title: QT_TR_NOOP("No playlists yet"),
        text: QT_TR_NOOP("Playlists you make or follow in Spotify show up here."),
    },
    albums: {
        glyph: "album",
        title: QT_TR_NOOP("No saved albums yet"),
        text: QT_TR_NOOP("Albums you save in Spotify show up here."),
    },
    artists: {
        glyph: "artist",
        title: QT_TR_NOOP("You don\u2019t follow any artists yet"),
        text: QT_TR_NOOP("Artists you follow in Spotify show up here."),
    },
    liked: {
        glyph: "heartOutline",
        title: QT_TR_NOOP("No liked songs yet"),
        text: QT_TR_NOOP("Tap the heart next to a title and the song shows up here."),
    },
    recent: {
        glyph: "history",
        title: QT_TR_NOOP("Nothing played yet"),
        text: QT_TR_NOOP("What you play in Spotify shows up here, from any device."),
    },
    queue: {
        glyph: "queue",
        title: QT_TR_NOOP("The queue is empty"),
        text: QT_TR_NOOP("Play something, or press Shift Enter on a song to queue it."),
    },
    playlist: {
        glyph: "playlist",
        title: QT_TR_NOOP("This playlist is empty"),
        text: QT_TR_NOOP("Add songs to it in Spotify."),
    },
    album: {
        glyph: "album",
        title: QT_TR_NOOP("This album has no playable songs"),
        text: QT_TR_NOOP("Spotify may not offer it in your country."),
    },
    artist: {
        glyph: "artist",
        title: QT_TR_NOOP("No albums from this artist"),
        text: QT_TR_NOOP("Try playing the artist from search instead."),
    },
    show: {
        glyph: "podcast",
        title: QT_TR_NOOP("No episodes yet"),
        text: QT_TR_NOOP("New episodes of this podcast show up here."),
    },
};

// A playlist shows it only when Spotify says it is empty (an unreadable one
// shows its note instead).
function emptyOf(page, query) {
    if (!page || (page.kind === "playlist" && !page.empty)) return null;
    const copy = COPY[page.kind];
    if (!copy) return null;
    const title = page.kind === "search" ? qsTr(copy.title).arg(query) : qsTr(copy.title);
    return { glyph: copy.glyph, title: title, text: qsTr(copy.text) };
}
