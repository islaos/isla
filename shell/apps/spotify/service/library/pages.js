// Drill-in pages (album, playlist, artist, show): a hero with facts and actions, then the page's rows.
.pragma library
.import "../format.js" as Format
.import "../rows.js" as Rows
.import "join.js" as Join
.import "lists.js" as Lists

const ITEMS_QUERY = { limit: 50, additional_types: "episode" };

function uriOf(kind, arg) {
    return arg.uri || "spotify:" + kind + ":" + arg.id;
}

function albumHero(a, saved) {
    const tracks = a.tracks || {};
    const n = a.total_tracks || tracks.total || 0;
    // The total time adds up only when every track is on the first page.
    const songs = Rows.count(n, "song") + (tracks.next || !tracks.items ? "" : ", " + Rows.mins(Rows.sumMs(tracks.items)));
    return Rows.hero({
        kindLabel: Rows.albumLabel(a),
        title: a.name,
        facts: [Rows.names(a.artists), Rows.yearOf(a.release_date), songs].filter(x => x).join(" \u00b7 "),
        image: Rows.bigImage(a.images),
        glyph: "album",
        uri: a.uri,
        play: { context_uri: a.uri },
        shuffle: true,
        save: { uri: a.uri, saved: saved }
    });
}

function loadAlbum(env, arg, cb) {
    const uri = uriOf("album", arg);
    Join.gets(env.api, { album: { path: "/albums/" + arg.id }, saved: Join.contains(uri) }, res => {
        if (!res.album.ok)
            return Join.fail(cb, res.album.error, res.album.status);
        const a = res.album.body;
        const rows = Lists.albumTrackRows(a.tracks, a.uri || uri, Format.imageOf(a.images, 64) || arg.image || "");
        const total = a.tracks && typeof a.tracks.total === "number" ? a.tracks.total : rows.length;
        cb(Lists.pagedResult([albumHero(a, Join.savedOf(res.saved)), ...rows], 1, total, rows.length === 0));
    });
}

// No play button for an empty playlist; your own playlists have no save.
function playlistHero(p, me, saved) {
    const n = Rows.playlistTotal(p);
    const own = !!(me && p.owner && p.owner.id === me.id);
    return Rows.hero({
        kindLabel: p.collaborative ? "Collaborative playlist" : "Playlist",
        title: p.name,
        facts: [Rows.ownerName(p), n === null ? "" : Rows.count(n, "song")].filter(x => x).join(" \u00b7 "),
        image: p.images && p.images.length > 0 ? p.images[0].url || "" : "",
        glyph: "playlist",
        uri: p.uri,
        play: n === 0 ? null : { context_uri: p.uri },
        shuffle: n !== 0,
        save: own ? null : { uri: p.uri, saved: saved }
    });
}

// `known` tells whether the playlist was readable for sure: a failed items
// request of a playlist of unknown owner shows the lock note.
function finishPlaylist(hero, answer, uri, known, cb) {
    if (!answer.ok && !known)
        return cb(Join.page([hero, Rows.lockedNote()], ""));
    if (!answer.ok)
        return Join.fail(cb, answer.error, answer.status);
    const rows = Lists.playlistItemRows(answer.body, uri);
    const total = typeof answer.body.total === "number" ? answer.body.total : rows.length;
    cb(Lists.pagedResult([hero, ...rows], 1, total, rows.length === 0));
}

// arg.readable (from the row) lets the items load alongside the metadata;
// without it they wait for the owner. Spotify lists only the songs of
// playlists you own or collaborate on, so other ones never ask for them.
function loadPlaylist(env, arg, cb) {
    const uri = uriOf("playlist", arg);
    const items = { path: "/playlists/" + arg.id + "/items", query: ITEMS_QUERY };
    const requests = { meta: { path: "/playlists/" + arg.id }, saved: Join.contains(uri) };
    if (arg.readable === true)
        requests.items = items;
    Join.gets(env.api, requests, res => {
        if (!res.meta.ok)
            return Join.fail(cb, res.meta.error, res.meta.status);
        const p = res.meta.body;
        const readable = Rows.playlistReadable(p, env.me);
        const hero = playlistHero(p, env.me, Join.savedOf(res.saved));
        if (readable === false)
            return cb(Join.page([hero, Rows.lockedNote()], ""));
        if (res.items)
            return finishPlaylist(hero, res.items, p.uri || uri, readable, cb);
        Join.get(env.api, items, answer => finishPlaylist(hero, answer, p.uri || uri, readable, cb));
    });
}

function artistHero(a, saved) {
    return Rows.hero({
        kindLabel: "Artist",
        title: a.name,
        facts: (a.genres || []).join(", ") || "Artist",
        image: Rows.bigImage(a.images),
        round: true,
        glyph: "artist",
        uri: a.uri,
        play: { context_uri: a.uri },
        shuffle: true,
        save: { uri: a.uri, saved: saved }
    });
}

// Up to three of the artist's songs from your top tracks, then from what
// you played lately.
function mostPlayed(id, res) {
    const top = res.top.ok ? Rows.itemsOf(res.top.body) : [];
    const recent = res.recent.ok ? Rows.itemsOf(res.recent.body).map(i => i.track) : [];
    const seen = {};
    const list = top.concat(recent).filter(t => t && t.uri && (t.artists || []).some(x => x.id === id) && !seen[t.uri] && (seen[t.uri] = true)).slice(0, 3);
    const uris = list.map(t => t.uri);
    if (list.length === 0)
        return [];
    return [Rows.header("Your most played", "from your history"), ...list.map((t, i) => Rows.trackRow(t, Rows.listPlay(uris, i)))];
}

function albumSections(answer) {
    const albums = answer.ok ? Rows.itemsOf(answer.body) : [];
    const rows = [];
    for (const [group, title] of [["album", "Albums"], ["single", "Singles and EPs"]]) {
        const list = albums.filter(a => String(a.album_group || a.album_type || "").toLowerCase() === group);
        if (list.length > 0)
            rows.push(Rows.header(title), ...list.map(Rows.albumRow));
    }
    return rows;
}

// Spotify rejects limit 20 on artist albums ("Invalid limit"); 10 works.
function loadArtist(env, arg, cb) {
    Join.gets(env.api, {
        artist: { path: "/artists/" + arg.id },
        albums: { path: "/artists/" + arg.id + "/albums", query: { include_groups: "album,single", limit: 10 } },
        top: { path: "/me/top/tracks", query: { limit: 50 } },
        recent: { path: "/me/player/recently-played", query: { limit: 30 } },
        saved: Join.contains(uriOf("artist", arg))
    }, res => {
        if (!res.artist.ok)
            return Join.fail(cb, res.artist.error, res.artist.status);
        const a = res.artist.body;
        const rows = [artistHero(a, Join.savedOf(res.saved)), ...mostPlayed(a.id || arg.id, res), ...albumSections(res.albums)];
        cb(Join.page(rows, "", rows.length === 1));
    });
}

function showHero(s, uri, saved) {
    return Rows.hero({
        kindLabel: "Podcast",
        title: s.name,
        facts: s.publisher || "",
        image: Rows.bigImage(s.images),
        glyph: "show",
        uri: uri,
        play: { context_uri: uri },
        shuffle: false,
        save: { uri: uri, saved: saved }
    });
}

// Podcasts have no shuffle; their episodes play one by one.
function loadShow(env, arg, cb) {
    const uri = uriOf("show", arg);
    Join.gets(env.api, {
        show: { path: "/shows/" + arg.id },
        episodes: { path: "/shows/" + arg.id + "/episodes", query: { limit: 10 } },
        saved: Join.contains(uri)
    }, res => {
        if (!res.show.ok)
            return Join.fail(cb, res.show.error, res.show.status);
        const s = res.show.body;
        const hero = showHero(s, s.uri || uri, Join.savedOf(res.saved));
        const episodes = res.episodes.ok ? Rows.itemsOf(res.episodes.body).filter(e => e.uri) : [];
        const art = Format.imageOf(s.images, 64);
        const rows = episodes.length > 0 ? [Rows.header("Episodes"), ...episodes.map(e => Rows.episodeRow(e, undefined, art))] : [];
        cb(Join.page([hero, ...rows], "", rows.length === 0));
    });
}
