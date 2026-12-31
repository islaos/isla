// Browser page rules: the root page for a section or query, drill-in labels, empty copy, sort labels and the Queue page's rows.
.pragma library
.import "../../service/rows/words.js" as Words
.import "../place/empty.js" as Empty

const TABS = ["home", "playlists", "albums", "artists", "liked", "recent", "queue"];
const FILTERS = ["all", "track", "artist", "album", "playlist", "show"];
const LABELS = { album: Words.ALBUM, artist: Words.ARTIST, playlist: Words.PLAYLIST, show: Words.PODCAST };
// What a list's sort control says (docs/terms.md).
const SORTS = {
    added: QT_TRID_NOOP("spotify.pages.recentlyAdded"),
    order: QT_TRID_NOOP("spotify.pages.yourOrder"),
    name: QT_TRID_NOOP("spotify.pages.aToZ"),
};

function sortLabel(sort) {
    return SORTS[sort] ? qsTrId(SORTS[sort]) : "";
}

// The root page spec: the search for a typed query, else the section.
function rootSpec(section, filter, query, contextUri) {
    if (query !== "")
        return { key: "search:" + filter + ":" + query, kind: "search", arg: { query: query, type: filter } }; // i18n: not text
    return { key: section, kind: section, arg: section === "queue" ? { contextUri: contextUri } : null };
}

// The spec of a drill-in page; `arg` is a row's `open` or a bare id (the
// cover click and the dev harness pass an id); null without an id.
function drillSpec(kind, arg) {
    const open = typeof arg === "string" ? { id: arg, title: "" } : arg;
    if (!open || !open.id) return null;
    return { key: kind + ":" + open.id, kind: kind, arg: open, title: open.title || "", kindLabel: LABELS[kind] || "" };
}

// The id `delta` steps from `id` in `ids`, wrapping.
function cycle(ids, id, delta) {
    return ids[(ids.indexOf(id) + delta + ids.length) % ids.length];
}

function emptyOf(page, query) {
    return Empty.emptyOf(page, query);
}

// The Queue page: load("queue") ("h:playing" + the current item, "h:next"
// + Spotify's queue) with Isla's own "Queued by you" list (Spotify.queuedByYou)
// before Spotify's. Isla's rows carry `inQueue` (their index in Isla's
// list): the list draws a grip and a remove button on them, and Enter plays
// them right away.
function queueRows(spotifyRows, queued) {
    const own = (queued || []).map((r, i) => {
        const copy = Object.assign({}, r, { key: "q:" + i + ":" + r.uri, inQueue: i, queueable: false, open: null });
        return Words.set(copy, "action", Words.phrase(Words.SKIP_TO)); // i18n: not text
    });
    const rows = (spotifyRows || []).slice();
    if (own.length === 0) return rows;
    const head = Words.put({
        kind: "header",
        key: "h:queued",
        title: Words.phrase(Words.QUEUED_BY_YOU),
        side: Words.count("song", own.length),
    });
    let at = rows.findIndex((r) => r.key === "h:next");
    if (at < 0) at = rows.length;
    rows.splice(at, 0, head, ...own);
    return rows;
}
