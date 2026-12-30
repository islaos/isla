// Artist drill-in page: hero, most played songs, albums and singles.
.pragma library
.import "../../rows/base.js" as Base
.import "../../rows/items.js" as Items
.import "../../rows/layout.js" as Layout
.import "../../rows/words.js" as Words
.import "../join.js" as Join
.import "uri.js" as Uri

function artistHero(a, saved) {
    return Layout.hero({
        kindLabel: Words.phrase(Words.ARTIST),
        title: a.name,
        facts: (a.genres || []).join(", ") || Words.phrase(Words.ARTIST),
        image: Base.bigImage(a.images),
        round: true,
        glyph: "artist",
        uri: a.uri,
        play: { context_uri: a.uri },
        shuffle: true,
        save: { uri: a.uri, saved: saved },
    });
}

// Up to three of the artist's songs from your top tracks, then from what
// you played lately.
function mostPlayed(id, res) {
    const top = res.top.ok ? Base.itemsOf(res.top.body) : [];
    const recent = res.recent.ok ? Base.itemsOf(res.recent.body).map((i) => i.track) : [];
    const seen = {};
    const list = top
        .concat(recent)
        .filter((t) => t && t.uri && (t.artists || []).some((x) => x.id === id) && !seen[t.uri] && (seen[t.uri] = true))
        .slice(0, 3);
    const uris = list.map((t) => t.uri);
    if (list.length === 0) return [];
    return [
        Layout.header(Words.phrase(Words.MOST_PLAYED), Words.phrase(Words.FROM_HISTORY)),
        ...list.map((t, i) => Items.trackRow(t, Base.listPlay(uris, i))),
    ];
}

function albumSections(answer) {
    const albums = answer.ok ? Base.itemsOf(answer.body) : [];
    const rows = [];
    for (const [group, title] of [
        ["album", Words.ALBUMS],
        ["single", Words.SINGLES],
    ]) {
        const list = albums.filter((a) => String(a.album_group || a.album_type || "").toLowerCase() === group);
        if (list.length > 0) rows.push(Layout.header(Words.phrase(title)), ...list.map(Items.albumRow));
    }
    return rows;
}

// Spotify rejects limit 20 on artist albums ("Invalid limit"); 10 works.
function loadArtist(env, arg, cb) {
    Join.gets(
        env.api,
        {
            artist: { path: "/artists/" + arg.id },
            albums: { path: "/artists/" + arg.id + "/albums", query: { include_groups: "album,single", limit: 10 } },
            top: { path: "/me/top/tracks", query: { limit: 50 } },
            recent: { path: "/me/player/recently-played", query: { limit: 30 } },
            saved: Join.contains(Uri.uriOf("artist", arg)),
        },
        (res) => {
            if (!res.artist.ok) return Join.fail(cb, res.artist.error, res.artist.status);
            const a = res.artist.body;
            const rows = [
                artistHero(a, Join.savedOf(res.saved)),
                ...mostPlayed(a.id || arg.id, res),
                ...albumSections(res.albums),
            ];
            cb(Join.page(rows, "", rows.length === 1));
        }
    );
}
