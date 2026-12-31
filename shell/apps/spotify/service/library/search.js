// Search: every type in sections (Songs, Artists, Albums, Playlists, Podcasts) or one type's rows.
.pragma library
.import "../rows/base.js" as Base
.import "../rows/items.js" as Items
.import "../rows/layout.js" as Layout
.import "../rows/words.js" as Words
.import "join.js" as Join

const TYPES = ["track", "artist", "album", "playlist", "show"];
// The "all" sections: [answer key, header, most rows].
const SECTIONS = [
    ["tracks", Words.SONGS, 4],
    ["artists", Words.ARTISTS, 3],
    ["albums", Words.ALBUMS, 3],
    ["playlists", Words.PLAYLISTS, 3],
    ["shows", Words.PODCASTS, 3],
];

// The rows of one answer key, at most `n`; songs play on as a list.
function rowsOf(key, body, n, me) {
    const items = Base.itemsOf(body[key])
        .filter((x) => x.uri)
        .slice(0, n);
    if (key === "tracks") {
        const uris = items.map((t) => t.uri);
        return items.map((t, i) => Items.trackRow(t, Base.listPlay(uris, i)));
    }
    const build = {
        artists: Items.artistRow,
        albums: Items.albumRow,
        playlists: (p) => Items.playlistRow(p, me),
        shows: Items.showRow,
    }[key];
    return items.map((x) => build(x));
}

function allRows(body, me) {
    const rows = [];
    for (const [key, title, n] of SECTIONS) {
        const list = rowsOf(key, body, n, me);
        if (list.length > 0) rows.push(Layout.header(Words.phrase(title)), ...list);
    }
    return rows;
}

// arg { query, type }: type all | track | artist | album | playlist | show.
// All asks for 5 of each type, one type for 10 (Spotify's most since Feb 2026).
function loadSearch(env, arg, cb) {
    const q = arg && arg.query ? String(arg.query).trim() : "";
    const type = arg && TYPES.indexOf(arg.type) >= 0 ? arg.type : "";
    if (!q) return cb(Join.page([], ""));
    const query = { q: q, type: type || TYPES.join(","), limit: type ? 10 : 5 };
    Join.get(env.api, { path: "/search", query: query }, (answer) => {
        if (!answer.ok) return Join.fail(cb, answer.error);
        cb(Join.page(type ? rowsOf(type + "s", answer.body, 10, env.me) : allRows(answer.body, env.me), ""));
    });
}
