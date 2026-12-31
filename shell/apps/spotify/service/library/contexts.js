// Recently played contexts (album, playlist, artist, show, liked) resolved to titles and art, cached by uri.
.pragma library
.import "../rows/base.js" as Base
.import "../rows/items.js" as Items
.import "../rows/layout.js" as Layout
.import "../rows/words.js" as Words
.import "join.js" as Join

const PATHS = { album: "/albums/", playlist: "/playlists/", artist: "/artists/", show: "/shows/" };

// album | playlist | artist | show | liked, or "" for a context Isla does not show.
function kindOf(uri) {
    if (/:collection(:|$)/.test(uri || "")) return "liked"; // i18n: not text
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
            title: Words.LIKED_SONGS,
            said: Words.phrase(Words.LIKED_SONGS),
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
    resolve(env, uri || "", null, (info) => cb((info && (info.said || info.title)) || "Spotify")); // i18n: not text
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
    return Layout.contextCard(info, likedTotal, openOf(info, me));
}

// A resume entry: the card plus its context kind.
function resumeRow(info, likedTotal, me) {
    return Object.assign(card(info, likedTotal, me), { kind: info.kind });
}
