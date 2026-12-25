// Recently played contexts (album, playlist, artist, show, liked) resolved to titles and art, cached by uri.
.pragma library
.import "../rows/base.js" as Base
.import "../rows/items.js" as Items
.import "join.js" as Join

const PATHS = { album: "/albums/", playlist: "/playlists/", artist: "/artists/", show: "/shows/" };
const GLYPHS = { album: "album", playlist: "playlist", artist: "artist", show: "show", liked: "liked" };

// album | playlist | artist | show | liked, or "" for a context Isla does not show.
function kindOf(uri) {
    if (/:collection(:|$)/.test(uri || "")) return "liked";
    const m = /^spotify:(album|playlist|artist|show):[^:]+$/.exec(uri || "");
    return m ? m[1] : "";
}

function idOf(uri) {
    return uri.split(":").pop();
}

// { kind, uri, id, title, image, artists, publisher, owner }: what cards,
// resume rows and the queue's "Next from" need.
function infoOf(kind, body, uri) {
    return {
        kind: kind,
        uri: uri,
        id: body.id || idOf(uri),
        title: body.name || "",
        image: Base.bigImage(body.images),
        artists: Base.names(body.artists),
        publisher: body.publisher || "",
        owner: body.owner || null,
        collaborative: !!body.collaborative,
    };
}

// The album or show a played item belongs to, when it is the context `uri`.
function parentOf(track, uri) {
    const parent = track ? track.album || track.show : null;
    return parent && parent.uri === uri ? parent : null;
}

// cb(info or null). `track` (optional) answers an album or show context it
// belongs to without a request.
function resolve(env, uri, track, cb) {
    const kind = kindOf(uri);
    if (kind === "liked")
        return cb({
            kind: kind,
            uri: uri,
            id: "",
            title: "Liked Songs",
            image: "",
            artists: "",
            publisher: "",
            owner: null,
        });
    if (!kind) return cb(null);
    if (env.contexts[uri]) return cb(env.contexts[uri]);
    const parent = parentOf(track, uri);
    if (parent && (kind === "album" || kind === "show")) {
        env.contexts[uri] = infoOf(kind, parent, uri);
        return cb(env.contexts[uri]);
    }
    Join.get(env.api, { path: PATHS[kind] + idOf(uri) }, (answer) => {
        if (answer.ok) env.contexts[uri] = infoOf(kind, answer.body, uri);
        cb(answer.ok ? env.contexts[uri] : null);
    });
}

// The context's name for "Next from <name>"; "Spotify" when unknown.
function nameOf(env, uri, cb) {
    resolve(env, uri || "", null, (info) => cb(info && info.title ? info.title : "Spotify"));
}

// Up to `n` distinct contexts of a recently-played page, newest first,
// resolved; cb(infos). A couple of spares cover contexts that fail.
function recent(env, answer, n, cb) {
    const seen = {};
    const picks = [];
    for (const item of answer.ok ? answer.body.items || [] : []) {
        const uri = item && item.context ? item.context.uri : "";
        if (uri && kindOf(uri) && !seen[uri] && picks.length < n + 2) {
            seen[uri] = true;
            picks.push({ uri: uri, track: item.track });
        }
    }
    Join.parallel(
        picks.map((p) => (done) => resolve(env, p.uri, p.track, done)),
        (infos) => cb(infos.filter((x) => x).slice(0, n))
    );
}

function subtitleOf(info, likedTotal) {
    if (info.kind === "liked") return likedTotal === null ? "Playlist" : Base.count(likedTotal, "song");
    return { album: info.artists, playlist: "Playlist", artist: "Artist", show: "Podcast" }[info.kind];
}

function openOf(info, me) {
    if (info.kind === "liked") return null;
    const open = { kind: info.kind, id: info.id, uri: info.uri, title: info.title, image: info.image };
    if (info.kind === "playlist") {
        const readable = Items.playlistReadable({ owner: info.owner, collaborative: info.collaborative }, me);
        if (readable !== null) open.readable = readable;
    }
    return open;
}

// A "Jump back in" card; `likedTotal` is the liked song count or null.
function card(info, likedTotal, me) {
    return {
        key: info.uri,
        title: info.title,
        subtitle: subtitleOf(info, likedTotal),
        image: info.image,
        mosaic: [],
        round: info.kind === "artist",
        glyph: GLYPHS[info.kind],
        uri: info.uri,
        play: { context_uri: info.uri },
        open: openOf(info, me),
    };
}

// A resume entry: the card plus its context kind.
function resumeRow(info, likedTotal, me) {
    return Object.assign(card(info, likedTotal, me), { kind: info.kind });
}
