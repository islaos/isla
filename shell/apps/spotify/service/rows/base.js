// Row builders, base: the row shape, counts and dates, and what Enter plays and opens.
.pragma library
.import "../format.js" as Format

// Art size for cards and heroes.
const BIG_ART = 300;

// Every row: { kind, key, title, subtitle, meta, image, mosaic, round, glyph,
// uri, play, open, queueable }, plus optional num, explicit, action, context,
// side. `glyph` draws when there is no art.
function row(kind, glyph, fields) {
    return Object.assign(
        {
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
            queueable: false,
        },
        fields
    );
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
    if (parts.length === 2) return Qt.formatDate(new Date(Number(parts[0]), Number(parts[1]) - 1, 1), "MMM yyyy");
    return parts[0];
}

function yearOf(date) {
    return date ? date.substring(0, 4) : "";
}

function names(list) {
    return (list || []).map((x) => x.name).join(", ");
}

function sumMs(list) {
    return (list || []).reduce((sum, t) => sum + ((t && t.duration_ms) || 0), 0);
}

// The art url for cards and heroes.
function bigImage(list) {
    return Format.imageOf(list, BIG_ART);
}

function itemsOf(page) {
    return ((page && page.items) || []).filter((x) => x);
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
