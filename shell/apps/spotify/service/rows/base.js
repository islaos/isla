// Row builders, base: the row shape, counts and dates, and what Enter plays and opens.
.pragma library
.import "../format.js" as Format
.import "words.js" as Words

// Art size for cards and heroes.
const BIG_ART = 300;

// Every row: { kind, key, title, subtitle, meta, image, mosaic, round, glyph,
// uri, play, open, queueable }, plus optional num, explicit, action, context,
// side. `glyph` draws when there is no art.
function row(kind, glyph, fields) {
    const made = Object.assign(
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
    return Words.put(made);
}

// A duration in whole minutes: "42 min", "1 h 5 min".
function mins(ms) {
    const m = Math.round(ms / 60000);
    return m >= 60 ? Math.floor(m / 60) + " h " + (m % 60) + " min" : m + " min"; // i18n: not text
}

// A release date, shown as "Oct 2", "Oct 2026" or "2026".
function shortDate(date) {
    return { date: date || "" };
}

// "Oct 2 \u00b7 42 min".
function releasedLine(release, ms) {
    return Words.join(
        " \u00b7 ",
        [release ? shortDate(release) : "", mins(ms)].filter((x) => x)
    );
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
