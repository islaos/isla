// Browser page rules: the root page for a section or query, drill-in labels, empty copy, sort labels and the Queue page's rows.
.pragma library

const TABS = ["home", "playlists", "albums", "artists", "liked", "recent", "queue"];
const FILTERS = ["all", "track", "artist", "album", "playlist", "show"];
const LABELS = { album: "Album", artist: "Artist", playlist: "Playlist", show: "Podcast" };
// What a list's sort control says (docs/terms.md).
const SORTS = { added: "Recently added", order: "Your order", name: "A to Z" };

function sortLabel(sort) {
    return SORTS[sort] || "";
}

// The root page spec: the search for a typed query, else the section.
function rootSpec(section, filter, query, contextUri) {
    if (query !== "")
        return { key: "search:" + filter + ":" + query, kind: "search", arg: { query: query, type: filter } };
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

// Empty-state copy for a page: an Icons glyph name, a title and a hint.
// A playlist shows it only when Spotify says it is empty (an unreadable
// one shows its note instead).
function emptyOf(page, query) {
    if (!page || (page.kind === "playlist" && !page.empty)) return null;
    return (
        {
            home: {
                glyph: "history",
                title: "Nothing here yet",
                text: "Play something in Spotify and Home fills up from your history.",
            },
            search: {
                glyph: "noResults",
                title: "No results for \u201c" + query + "\u201d",
                text: "Check the spelling, or try an artist or album name.",
            },
            playlists: {
                glyph: "playlist",
                title: "No playlists yet",
                text: "Playlists you make or follow in Spotify show up here.",
            },
            albums: { glyph: "album", title: "No saved albums yet", text: "Albums you save in Spotify show up here." },
            artists: {
                glyph: "artist",
                title: "You don\u2019t follow any artists yet",
                text: "Artists you follow in Spotify show up here.",
            },
            liked: {
                glyph: "heartOutline",
                title: "No liked songs yet",
                text: "Tap the heart next to a title and the song shows up here.",
            },
            recent: {
                glyph: "history",
                title: "Nothing played yet",
                text: "What you play in Spotify shows up here, from any device.",
            },
            queue: {
                glyph: "queue",
                title: "The queue is empty",
                text: "Play something, or press Shift Enter on a song to queue it.",
            },
            playlist: { glyph: "playlist", title: "This playlist is empty", text: "Add songs to it in Spotify." },
            album: {
                glyph: "album",
                title: "This album has no playable songs",
                text: "Spotify may not offer it in your country.",
            },
            artist: {
                glyph: "artist",
                title: "No albums from this artist",
                text: "Try playing the artist from search instead.",
            },
            show: { glyph: "podcast", title: "No episodes yet", text: "New episodes of this podcast show up here." },
        }[page.kind] || null
    );
}

// The Queue page: load("queue") ("h:playing" + the current item, "h:next"
// + Spotify's queue) with Isla's own "Queued by you" list (Spotify.queuedByYou)
// before Spotify's. Isla's rows carry `inQueue` (their index in Isla's
// list): the list draws a grip and a remove button on them, and Enter plays
// them right away.
function queueRows(spotifyRows, queued) {
    const own = (queued || []).map((r, i) =>
        Object.assign({}, r, {
            key: "q:" + i + ":" + r.uri,
            inQueue: i,
            action: "Skip to",
            queueable: false,
            open: null,
        })
    );
    const rows = (spotifyRows || []).slice();
    if (own.length === 0) return rows;
    const head = {
        kind: "header",
        key: "h:queued",
        title: "Queued by you",
        side: own.length === 1 ? "1 song" : own.length + " songs",
    };
    let at = rows.findIndex((r) => r.key === "h:next");
    if (at < 0) at = rows.length;
    rows.splice(at, 0, head, ...own);
    return rows;
}
