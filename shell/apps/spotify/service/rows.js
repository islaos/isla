// Row builders: Spotify API objects as the rows the browser draws, with what Enter plays and opens.
.pragma library
.import "format.js" as Format

// Art sizes: list rows, and cards and heroes.
const ROW_ART = 64;
const BIG_ART = 300;

// Every row: { kind, key, title, subtitle, meta, image, mosaic, round, glyph,
// uri, play, open, queueable }, plus optional num, explicit, action, context,
// side. `glyph` draws when there is no art.
function row(kind, glyph, fields) {
    return Object.assign({
        kind: kind,
        key: fields.uri,
        title: "",
        subtitle: "",
        meta: "",
        image: "",
        mosaic: [],
        round: false,
        glyph: glyph,
        uri: "",
        play: null,
        open: null,
        queueable: false
    }, fields);
}

// "1 song", "12 songs", "5,000 songs" (the system locale's grouping).
function count(n, word) {
    return n === 1 ? "1 " + word : Number(n).toLocaleString(Qt.locale(), "f", 0) + " " + word + "s";
}

// A duration in whole minutes: "42 min", "1 h 5 min".
function mins(ms) {
    const m = Math.round(ms / 60000);
    return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min";
}

// A release date as "Oct 2" (day precision), "Oct 2026" (month) or "2026",
// in the system locale.
function shortDate(date) {
    const parts = (date || "").split("-");
    if (parts.length === 3)
        return Qt.formatDate(new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2])), "MMM d");
    if (parts.length === 2)
        return Qt.formatDate(new Date(Number(parts[0]), Number(parts[1]) - 1, 1), "MMM yyyy");
    return parts[0];
}

function yearOf(date) {
    return date ? date.substring(0, 4) : "";
}

function names(list) {
    return (list || []).map(x => x.name).join(", ");
}

function sumMs(list) {
    return (list || []).reduce((sum, t) => sum + ((t && t.duration_ms) || 0), 0);
}

// The art url for cards and heroes.
function bigImage(list) {
    return Format.imageOf(list, BIG_ART);
}

function itemsOf(page) {
    return ((page && page.items) || []).filter(x => x);
}

// Drill-in target of a row or card: { kind, id, uri, title, image }.
function openOf(kind, obj, image) {
    return { kind: kind, id: obj.id, uri: obj.uri, title: obj.name, image: image };
}

// Plays a run of tracks as a list: Enter on row i starts there and the
// rest of the list follows.
function listPlay(uris, index) {
    return { uris: uris.slice(index, index + 100), offset: { position: 0 } };
}

function collectionUri(me) {
    return "spotify:user:" + (me ? me.id : "") + ":collection";
}

// Liked songs play in the account's collection context; older accounts
// reject it, and the loaded songs then play as a plain list.
function likedPlay(uri, uris, me) {
    return { context_uri: collectionUri(me), offset: { uri: uri }, fallback: listPlay(uris, uris.indexOf(uri)) };
}

function trackRow(t, play, fallbackImage) {
    return row("track", "note", {
        uri: t.uri,
        title: t.name,
        subtitle: Format.artistsOf(t),
        image: t.album ? Format.imageOf(t.album.images, ROW_ART) : (fallbackImage || ""),
        meta: Format.formatTime(t.duration_ms || 0),
        play: play,
        queueable: true,
        explicit: !!t.explicit
    });
}

// `play` undefined plays the episode alone; null leaves Enter unbound.
function episodeRow(e, play, fallbackImage) {
    const art = e.images && e.images.length > 0 ? e.images : (e.show ? e.show.images : null);
    return row("episode", "show", {
        uri: e.uri,
        title: e.name,
        subtitle: [shortDate(e.release_date), mins(e.duration_ms || 0)].filter(x => x).join(" \u00b7 "),
        image: Format.imageOf(art, ROW_ART) || fallbackImage || "",
        play: play === undefined ? { uris: [e.uri] } : play,
        queueable: true,
        explicit: !!e.explicit
    });
}

// A playable item (track or episode) as its row.
function itemRow(t, play, fallbackImage) {
    return t.type === "episode" ? episodeRow(t, play, fallbackImage) : trackRow(t, play, fallbackImage);
}

function albumLabel(a) {
    return String(a.album_type || "").toLowerCase() === "single" ? "Single" : "Album";
}

function albumRow(a) {
    const image = Format.imageOf(a.images, ROW_ART);
    return row("album", "album", {
        uri: a.uri,
        title: a.name,
        subtitle: albumLabel(a) + " \u00b7 " + names(a.artists),
        image: image,
        meta: yearOf(a.release_date),
        play: { context_uri: a.uri },
        open: openOf("album", a, image)
    });
}

function artistRow(a) {
    const image = Format.imageOf(a.images, ROW_ART);
    return row("artist", "artist", {
        uri: a.uri,
        title: a.name,
        subtitle: "Artist",
        image: image,
        round: true,
        play: { context_uri: a.uri },
        open: openOf("artist", a, image)
    });
}

// The song count of a playlist, or null when Spotify leaves it out.
function playlistTotal(p) {
    const page = p.items || p.tracks;
    return page && typeof page.total === "number" ? page.total : null;
}

function ownerName(p) {
    return p.owner ? (p.owner.display_name || p.owner.id) : "";
}

// Spotify only lists the songs of playlists you own or collaborate on.
// `me` is { id, name } of the signed-in account; null answers unknown.
function playlistReadable(p, me) {
    if (p.collaborative)
        return true;
    return me ? !!(p.owner && p.owner.id === me.id) : null;
}

function playlistRow(p, me) {
    const total = playlistTotal(p);
    const image = Format.imageOf(p.images, ROW_ART);
    const open = openOf("playlist", p, image);
    const readable = playlistReadable(p, me);
    if (readable !== null)
        open.readable = readable;
    return row("playlist", "playlist", {
        uri: p.uri,
        title: p.name,
        subtitle: "Playlist \u00b7 " + ownerName(p),
        image: image,
        meta: total === null ? "" : count(total, "song"),
        play: total === 0 ? null : { context_uri: p.uri },
        open: open
    });
}

// Podcasts open on Enter; their episodes play.
function showRow(s) {
    const image = Format.imageOf(s.images, ROW_ART);
    return row("show", "show", {
        uri: s.uri,
        title: s.name,
        subtitle: "Podcast \u00b7 " + (s.publisher || ""),
        image: image,
        open: openOf("show", s, image)
    });
}

function header(title, side, key) {
    return { kind: "header", key: key || "h:" + title, title: title, side: side || "" };
}

// A row of cards: items { key, title, subtitle, image, mosaic, round, glyph, uri, play, open }.
function cards(key, items) {
    return { kind: "cards", key: key, items: items };
}

function artistCard(a) {
    const image = Format.imageOf(a.images, BIG_ART);
    return {
        key: a.uri,
        title: a.name,
        subtitle: "Artist",
        image: image,
        mosaic: [],
        round: true,
        glyph: "artist",
        uri: a.uri,
        play: { context_uri: a.uri },
        open: openOf("artist", a, image)
    };
}

// A drill page's head: play (spec or null), shuffle (bool), save (null or { uri, saved }).
function hero(fields) {
    return Object.assign({
        kind: "hero",
        key: "hero",
        kindLabel: "",
        title: "",
        facts: "",
        image: "",
        mosaic: [],
        round: false,
        glyph: "",
        uri: "",
        play: null,
        shuffle: false,
        save: null,
        open: null
    }, fields);
}

function lockedNote() {
    return {
        kind: "note",
        key: "note",
        glyph: "lock",
        title: "Spotify doesn\u2019t list this playlist\u2019s songs",
        text: "It only lists songs of playlists you own. Playing it works as usual."
    };
}
