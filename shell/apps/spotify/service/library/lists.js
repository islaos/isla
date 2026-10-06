// Paged lists: Your playlists, Liked Songs, and the page mappers loadMore() follows for every paged kind.
.pragma library
.import "../rows.js" as Rows
.import "join.js" as Join

function likedTracks(body) {
    return ((body && body.items) || []).map(i => i && i.track).filter(t => t && t.uri);
}

function likedRows(body, me) {
    const list = likedTracks(body);
    const uris = list.map(t => t.uri);
    return list.map(t => Rows.trackRow(t, Rows.likedPlay(t.uri, uris, me)));
}

// Playlist items (`item`, formerly `track`) play in the playlist from the song.
function playlistItemRows(body, uri) {
    return ((body && body.items) || []).map(i => i && (i.item || i.track)).filter(t => t && t.uri).map(t => Rows.itemRow(t, { context_uri: uri, offset: { uri: t.uri } }));
}

// Album tracks carry no album, so they take its art; rows show the track number.
function albumTrackRows(body, uri, image) {
    return ((body && body.items) || []).filter(t => t && t.uri).map(t => {
        const row = Rows.trackRow(t, { context_uri: uri, offset: { uri: t.uri } }, image);
        row.num = t.track_number;
        return row;
    });
}

// The row mapper of one page of a paged kind (no headers or heroes), or
// undefined for kinds that do not page. arg is the page's open target.
function pageMapper(kind, arg, me) {
    return {
        playlists: body => Rows.itemsOf(body).map(p => Rows.playlistRow(p, me)),
        liked: body => likedRows(body, me),
        playlist: body => playlistItemRows(body, arg.uri || "spotify:playlist:" + arg.id),
        album: body => albumTrackRows(body, arg.uri || "spotify:album:" + arg.id, arg.image || "")
    }[kind];
}

// One page at `path` (a path or a `next` URL) through `toRows`.
function loadPage(env, path, query, toRows, cb) {
    Join.get(env.api, { path: path, query: query }, answer => {
        if (!answer.ok)
            return Join.fail(cb, answer.error);
        cb(Join.page(toRows(answer.body), answer.body.next));
    });
}

function loadPlaylists(env, arg, cb) {
    loadPage(env, "/me/playlists", { limit: 50 }, body => {
        const rows = pageMapper("playlists", arg, env.me)(body);
        return rows.length > 0 ? [Rows.header("Your playlists", Rows.count(body.total || rows.length, "playlist")), ...rows] : [];
    }, cb);
}

// The duration adds up only when every song is on the first page.
function likedHero(body, me) {
    const list = likedTracks(body);
    const total = typeof body.total === "number" ? body.total : list.length;
    const facts = Rows.count(total, "song") + (body.next || list.length === 0 ? "" : " \u00b7 " + Rows.mins(Rows.sumMs(list)));
    return Rows.hero({
        kindLabel: "Playlist",
        title: "Liked Songs",
        facts: facts,
        glyph: "liked",
        uri: Rows.collectionUri(me),
        play: { context_uri: Rows.collectionUri(me), fallback: Rows.listPlay(list.map(t => t.uri), 0) },
        shuffle: true,
        save: null
    });
}

function loadLiked(env, arg, cb) {
    Join.get(env.api, { path: "/me/tracks", query: { limit: 50 } }, answer => {
        if (!answer.ok)
            return Join.fail(cb, answer.error);
        const rows = likedRows(answer.body, env.me);
        cb(Join.page([likedHero(answer.body, env.me), ...rows], answer.body.next, rows.length === 0));
    });
}
