// Playlist drill-in page: hero, then the items when readable.
.pragma library
.import "../../rows/base.js" as Base
.import "../../rows/items.js" as Items
.import "../../rows/layout.js" as Layout
.import "../../rows/words.js" as Words
.import "../join.js" as Join
.import "../lists.js" as Lists
.import "uri.js" as Uri

// No play button for an empty playlist; your own playlists have no save.
function playlistHero(p, me, saved) {
    const n = Items.playlistTotal(p);
    const own = !!(me && p.owner && p.owner.id === me.id);
    return Layout.hero({
        kindLabel: Words.phrase(p.collaborative ? Words.COLLABORATIVE : Words.PLAYLIST),
        title: p.name,
        facts: Words.join(
            " \u00b7 ",
            [Items.ownerName(p), n === null ? "" : Words.count("song", n)].filter((x) => x)
        ),
        image: p.images && p.images.length > 0 ? p.images[0].url || "" : "",
        glyph: "playlist",
        uri: p.uri,
        play: n === 0 ? null : { context_uri: p.uri },
        shuffle: n !== 0,
        save: own ? null : { uri: p.uri, saved: saved },
    });
}

// `known` tells whether the playlist was readable for sure: a failed items
// request of a playlist of unknown owner shows the lock note.
function finishPlaylist(hero, answer, uri, known, cb) {
    if (!answer.ok && !known) return cb(Join.page([hero, Layout.lockedNote()], ""));
    if (!answer.ok) return Join.fail(cb, answer.error, answer.status);
    const rows = Lists.playlistItemRows(answer.body, uri);
    const total = typeof answer.body.total === "number" ? answer.body.total : rows.length;
    cb(Lists.pagedResult([hero, ...rows], 1, total, rows.length === 0));
}

// arg.readable (from the row) lets the items load alongside the metadata;
// without it they wait for the owner. Spotify lists only the songs of
// playlists you own or collaborate on, so other ones never ask for them.
function loadPlaylist(env, arg, cb) {
    const uri = Uri.uriOf("playlist", arg);
    const items = { path: "/playlists/" + arg.id + "/items", query: Uri.ITEMS_QUERY };
    const requests = { meta: { path: "/playlists/" + arg.id }, saved: Join.contains(uri) };
    if (arg.readable === true) requests.items = items;
    Join.gets(env.api, requests, (res) => {
        if (!res.meta.ok) return Join.fail(cb, res.meta.error, res.meta.status);
        const p = res.meta.body;
        const readable = Items.playlistReadable(p, env.me);
        const hero = playlistHero(p, env.me, Join.savedOf(res.saved));
        if (readable === false) return cb(Join.page([hero, Layout.lockedNote()], ""));
        if (res.items) return finishPlaylist(hero, res.items, p.uri || uri, readable, cb);
        Join.get(env.api, items, (answer) => finishPlaylist(hero, answer, p.uri || uri, readable, cb));
    });
}
