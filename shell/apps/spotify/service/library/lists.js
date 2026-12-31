// Library lists paged by offset (Your playlists, Your albums, Liked Songs, a playlist's or album's songs) and Artists you follow.
.pragma library
.import "../rows/base.js" as Base
.import "../rows/items.js" as Items
.import "../rows/layout.js" as Layout
.import "../rows/words.js" as Words
.import "join.js" as Join

// Every paged list answers its first page with `paged: true`, the item
// `total` Spotify reports and the `prefix` of rows before the items (a
// header or a hero); the browser fills the rest with placeholders and asks
// loadAt() for the page of 50 under them.
const PAGE = 50;
// Artists you follow page by cursor only, so they load whole, up to this.
const MAX_ARTISTS = 2000;

function likedTracks(body) {
    return ((body && body.items) || []).filter((i) => i && i.track && i.track.uri);
}

function likedRows(body, me) {
    const items = likedTracks(body);
    const uris = items.map((i) => i.track.uri);
    return items.map((i) =>
        Object.assign(Items.trackRow(i.track, Base.likedPlay(i.track.uri, uris, me)), { addedAt: i.added_at || "" })
    );
}

// Playlist items (`item`, formerly `track`) play in the playlist from the song.
function playlistItemRows(body, uri) {
    return ((body && body.items) || [])
        .filter((i) => i && (i.item || i.track) && (i.item || i.track).uri)
        .map((i) => {
            const t = i.item || i.track;
            return Object.assign(Items.itemRow(t, { context_uri: uri, offset: { uri: t.uri } }), {
                addedAt: i.added_at || "",
            });
        });
}

// Album tracks carry no album, so they take its art; rows show the track number.
function albumTrackRows(body, uri, image) {
    return ((body && body.items) || [])
        .filter((t) => t && t.uri)
        .map((t) => {
            const row = Items.trackRow(t, { context_uri: uri, offset: { uri: t.uri } }, image);
            row.num = t.track_number;
            return row;
        });
}

function savedAlbumRows(body) {
    return ((body && body.items) || [])
        .filter((i) => i && i.album && i.album.uri)
        .map((i) => Object.assign(Items.albumRow(i.album), { addedAt: i.added_at || "" }));
}

// Where a paged kind's pages come from, and how one page becomes rows.
function source(kind, given, me) {
    const arg = given || {};
    const uri = (k) => arg.uri || "spotify:" + k + ":" + arg.id;
    return {
        playlists: { path: "/me/playlists", rows: (body) => Base.itemsOf(body).map((p) => Items.playlistRow(p, me)) },
        albums: { path: "/me/albums", rows: savedAlbumRows },
        liked: { path: "/me/tracks", rows: (body) => likedRows(body, me) },
        playlist: {
            path: "/playlists/" + arg.id + "/items",
            query: { additional_types: "episode" },
            rows: (body) => playlistItemRows(body, uri("playlist")),
        },
        album: {
            path: "/albums/" + arg.id + "/tracks",
            rows: (body) => albumTrackRows(body, uri("album"), arg.image || ""),
        },
    }[kind];
}

// The first page's result: `rows` (head rows, then the items), with the
// paging facts the browser needs.
function pagedResult(rows, prefix, total, empty) {
    return Object.assign(Join.page(rows, "", empty), { paged: true, prefix: prefix, total: total });
}

// The page of a paged kind at item `offset`: cb({ rows, total, error }).
function loadAt(env, kind, arg, offset, cb) {
    const src = source(kind, arg, env.me);
    if (!src) return Join.fail(cb, qsTrId("spotify.lists.thisListDoesntPage"));
    Join.get(
        env.api,
        { path: src.path, query: Object.assign({ limit: PAGE, offset: offset }, src.query || {}) },
        (answer) => {
            if (!answer.ok) return Join.fail(cb, answer.error, answer.status);
            cb(
                Object.assign(Join.page(src.rows(answer.body), ""), {
                    total: typeof answer.body.total === "number" ? answer.body.total : -1,
                })
            );
        }
    );
}

// A root list with a header: "Your playlists" or "Your albums" and its
// count, which also holds the list's sort.
function loadRootList(env, kind, title, word, cb) {
    const src = source(kind, {}, env.me);
    Join.get(env.api, { path: src.path, query: { limit: PAGE, offset: 0 } }, (answer) => {
        if (!answer.ok) return Join.fail(cb, answer.error, answer.status);
        const rows = src.rows(answer.body);
        const total = typeof answer.body.total === "number" ? answer.body.total : rows.length;
        if (rows.length === 0) return cb(Join.page([], ""));
        const head = Object.assign(Layout.countHeader(title, word, total), { sortable: true });
        cb(pagedResult([head, ...rows], 1, total, false));
    });
}

function loadPlaylists(env, arg, cb) {
    loadRootList(env, "playlists", Words.YOUR_PLAYLISTS, "playlist", cb);
}

function loadAlbums(env, arg, cb) {
    loadRootList(env, "albums", Words.YOUR_ALBUMS, "album", cb);
}

// Follows the `next` cursor URLs to the end, then answers every artist at
// once (Spotify's order; the browser sorts them by name).
function followArtists(env, url, found, cb) {
    Join.get(env.api, { path: url, query: url.indexOf("?") < 0 ? { type: "artist", limit: PAGE } : {} }, (answer) => {
        // A page failing part way fails the whole list: a partial one would
        // read (and be cached) as everything you follow.
        if (!answer.ok) return cb(null, answer);
        const page = answer.body.artists || {};
        const all = found.concat(Base.itemsOf(page));
        if (page.next && all.length < MAX_ARTISTS) return followArtists(env, page.next, all, cb);
        cb(all, "");
    });
}

function loadArtists(env, arg, cb) {
    followArtists(env, "/me/following", [], (artists, failed) => {
        if (!artists) return Join.fail(cb, failed.error, failed.status);
        if (artists.length === 0) return cb(Join.page([], ""));
        const head = Layout.countHeader(Words.FOLLOWED, "artist", artists.length);
        cb(
            Object.assign(Join.page([head, ...artists.map(Items.artistRow)], ""), {
                complete: true,
                prefix: 1,
                total: artists.length,
            })
        );
    });
}

// The duration adds up only when every song is on the first page.
function likedHero(body, me) {
    const list = likedTracks(body).map((i) => i.track);
    const total = typeof body.total === "number" ? body.total : list.length;
    const facts = Layout.countFacts("song", total, body.next || list.length === 0 ? "" : Base.mins(Base.sumMs(list)));
    return Layout.hero({
        kindLabel: Words.phrase(Words.PLAYLIST),
        title: Words.phrase(Words.LIKED_SONGS),
        facts: facts,
        glyph: "liked",
        uri: Base.collectionUri(me),
        play: {
            context_uri: Base.collectionUri(me),
            fallback: Base.listPlay(
                list.map((t) => t.uri),
                0
            ),
        },
        shuffle: true,
        sortable: true,
        save: null,
    });
}

function loadLiked(env, arg, cb) {
    Join.get(env.api, { path: "/me/tracks", query: { limit: PAGE, offset: 0 } }, (answer) => {
        if (!answer.ok) return Join.fail(cb, answer.error, answer.status);
        const rows = likedRows(answer.body, env.me);
        const total = typeof answer.body.total === "number" ? answer.body.total : rows.length;
        cb(pagedResult([likedHero(answer.body, env.me), ...rows], 1, total, rows.length === 0));
    });
}
