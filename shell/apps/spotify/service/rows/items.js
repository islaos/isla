// Row builders, items: tracks, episodes, albums, artists, playlists and podcasts as rows.
.pragma library
.import "../format.js" as Format
.import "base.js" as Base
.import "words.js" as Words

// Art size for list rows.
const ROW_ART = 64;

function trackRow(t, play, fallbackImage) {
    // i18n: not text
    return Base.row("track", "note", {
        uri: t.uri,
        title: t.name,
        subtitle: Format.artistsOf(t),
        image: t.album ? Format.imageOf(t.album.images, ROW_ART) : fallbackImage || "",
        meta: Format.formatTime(t.duration_ms || 0),
        play: play,
        queueable: true,
        explicit: !!t.explicit,
    });
}

// `play` undefined plays the episode alone; null leaves Enter unbound.
function episodeRow(e, play, fallbackImage) {
    const art = e.images && e.images.length > 0 ? e.images : e.show ? e.show.images : null;
    // i18n: not text
    return Base.row("episode", "show", {
        uri: e.uri,
        title: e.name,
        subtitle: Base.releasedLine(e.release_date, e.duration_ms || 0),
        image: Format.imageOf(art, ROW_ART) || fallbackImage || "",
        play: play === undefined ? { uris: [e.uri] } : play,
        queueable: true,
        explicit: !!e.explicit,
    });
}

// A playable item (track or episode) as its row.
function itemRow(t, play, fallbackImage) {
    return t.type === "episode" ? episodeRow(t, play, fallbackImage) : trackRow(t, play, fallbackImage);
}

function albumLabel(a) {
    return String(a.album_type || "").toLowerCase() === "single" ? Words.SINGLE : Words.ALBUM;
}

function albumRow(a) {
    const image = Format.imageOf(a.images, ROW_ART);
    // i18n: not text
    return Base.row("album", "album", {
        uri: a.uri,
        title: a.name,
        subtitle: Words.join(" \u00b7 ", [Words.phrase(albumLabel(a)), Base.names(a.artists)]),
        image: image,
        meta: Base.yearOf(a.release_date),
        play: { context_uri: a.uri },
        open: Base.openOf("album", a, image),
    });
}

function artistRow(a) {
    const image = Format.imageOf(a.images, ROW_ART);
    // i18n: not text
    return Base.row("artist", "artist", {
        uri: a.uri,
        title: a.name,
        subtitle: Words.phrase(Words.ARTIST),
        image: image,
        round: true,
        play: { context_uri: a.uri },
        open: Base.openOf("artist", a, image),
    });
}

// The song count of a playlist, or null when Spotify leaves it out.
function playlistTotal(p) {
    const page = p.items || p.tracks;
    return page && typeof page.total === "number" ? page.total : null;
}

function ownerName(p) {
    return p.owner ? p.owner.display_name || p.owner.id : "";
}

// Spotify only lists the songs of playlists you own or collaborate on.
// `me` is { id, name } of the signed-in account; null answers unknown.
function playlistReadable(p, me) {
    if (p.collaborative) return true;
    return me ? !!(p.owner && p.owner.id === me.id) : null;
}

function playlistRow(p, me) {
    const total = playlistTotal(p);
    const image = Format.imageOf(p.images, ROW_ART);
    const open = Base.openOf("playlist", p, image);
    const readable = playlistReadable(p, me);
    if (readable !== null) open.readable = readable;
    // i18n: not text
    return Base.row("playlist", "playlist", {
        uri: p.uri,
        title: p.name,
        subtitle: Words.phrase(Words.PLAYLIST_BY, ownerName(p)),
        image: image,
        meta: total === null ? "" : Words.count("song", total),
        play: total === 0 ? null : { context_uri: p.uri },
        open: open,
    });
}

// Podcasts open on Enter; their episodes play.
function showRow(s) {
    const image = Format.imageOf(s.images, ROW_ART);
    // i18n: not text
    return Base.row("show", "show", {
        uri: s.uri,
        title: s.name,
        subtitle: Words.phrase(Words.PODCAST_BY, s.publisher || ""),
        image: image,
        open: Base.openOf("show", s, image),
    });
}
