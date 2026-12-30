// The Home page (recent contexts, top songs, top artists, playlists) and the player's resume rows.
.pragma library
.import "../rows/base.js" as Base
.import "../rows/items.js" as Items
.import "../rows/layout.js" as Layout
.import "../rows/words.js" as Words
.import "contexts.js" as Contexts
.import "join.js" as Join

const RECENT = { path: "/me/player/recently-played", query: { limit: 30 } };
const LIKED_TOTAL = { path: "/me/tracks", query: { limit: 1 } };

function likedTotal(answer) {
    return answer.ok && typeof answer.body.total === "number" ? answer.body.total : null;
}

// The items of an answer, or none when it failed (a 403 without the
// user-top-read scope hides its section like any error).
function itemsOf(answer, n) {
    return answer.ok ? Base.itemsOf(answer.body).slice(0, n) : [];
}

function topSongs(answer) {
    const list = itemsOf(answer, 4).filter((t) => t.uri);
    const uris = list.map((t) => t.uri);
    if (list.length === 0) return [];
    return [
        Layout.header(Words.phrase(Words.TOP_SONGS), Words.phrase(Words.ONLY_YOU)),
        ...list.map((t, i) => Items.trackRow(t, Base.listPlay(uris, i))),
    ];
}

function homeRows(env, res, contexts) {
    const total = likedTotal(res.liked);
    const rows = [];
    if (contexts.length > 0)
        rows.push(
            Layout.header(Words.phrase(Words.JUMP_BACK_IN)),
            Layout.cards(
                "c:jump",
                contexts.map((info) => Contexts.card(info, total, env.me))
            )
        );
    rows.push(...topSongs(res.top));
    const artists = itemsOf(res.artists, 5);
    if (artists.length > 0)
        rows.push(
            Layout.header(Words.phrase(Words.YOUR_ARTISTS)),
            Layout.cards("c:artists", artists.map(Layout.artistCard))
        );
    const lists = itemsOf(res.playlists, 4);
    if (lists.length > 0)
        rows.push(Layout.header(Words.phrase(Words.YOUR_PLAYLISTS)), ...lists.map((p) => Items.playlistRow(p, env.me)));
    return rows;
}

// Every section is its own request; a failed or empty one is left out, and
// the page errors only when all of them failed.
function loadHome(env, arg, cb) {
    Join.gets(
        env.api,
        {
            recent: RECENT,
            liked: LIKED_TOTAL,
            top: { path: "/me/top/tracks", query: { time_range: "short_term", limit: 4 } },
            artists: { path: "/me/top/artists", query: { limit: 5 } },
            playlists: { path: "/me/playlists", query: { limit: 4 } },
        },
        (res) => {
            if (Object.keys(res).every((k) => !res[k].ok)) return Join.fail(cb, res.recent.error);
            Contexts.recent(env, res.recent, 5, (contexts) => cb(Join.page(homeRows(env, res, contexts), "")));
        }
    );
}

// Up to three recently played contexts as rows { kind (album | playlist |
// artist | show | liked), key, title, subtitle, image, mosaic, round, glyph,
// uri, play, open }.
function loadResume(env, arg, cb) {
    Join.gets(env.api, { recent: RECENT, liked: LIKED_TOTAL }, (res) => {
        if (!res.recent.ok) return Join.fail(cb, res.recent.error);
        const total = likedTotal(res.liked);
        Contexts.recent(env, res.recent, 3, (contexts) =>
            cb(
                Join.page(
                    contexts.map((info) => Contexts.resumeRow(info, total, env.me)),
                    ""
                )
            )
        );
    });
}
