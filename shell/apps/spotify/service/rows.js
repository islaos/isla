// Turns Spotify API pages into the flat rows the browser draws, with what Enter plays for each.
.pragma library
.import "format.js" as Format

// Every list in the view is an array of rows:
// { kind: track|album|artist|playlist|device|header, key, title,
//   subtitle, image, meta, uri, play, open, queueable, current }
function trackRow(t, play, fallbackImage) {
    return {
        kind: "track",
        key: t.uri,
        uri: t.uri,
        title: t.name,
        subtitle: Format.artistsOf(t),
        image: t.album ? Format.imageOf(t.album.images, 64) : (fallbackImage || ""),
        meta: Format.formatTime(t.duration_ms || 0),
        play: play,
        open: null,
        queueable: true
    };
}

function albumRow(a) {
    const year = a.release_date ? a.release_date.substring(0, 4) : "";
    return {
        kind: "album",
        key: a.uri,
        uri: a.uri,
        title: a.name,
        subtitle: (a.album_type === "single" ? "Single by " : "Album by ") + (a.artists || []).map(x => x.name).join(", "),
        image: Format.imageOf(a.images, 64),
        meta: year,
        play: { context_uri: a.uri },
        open: { kind: "album", id: a.id, title: a.name, image: Format.imageOf(a.images, 64), uri: a.uri }
    };
}

function artistRow(a) {
    return {
        kind: "artist",
        key: a.uri,
        uri: a.uri,
        title: a.name,
        subtitle: "Artist",
        image: Format.imageOf(a.images, 64),
        meta: "",
        play: { context_uri: a.uri },
        open: { kind: "artist", id: a.id, title: a.name, uri: a.uri }
    };
}

// `me` is { id, name } of the signed-in account, or null.
function playlistRow(p, me) {
    const total = p.items ? p.items.total : (p.tracks ? p.tracks.total : 0);
    const owner = p.owner ? (p.owner.display_name || p.owner.id) : "";
    // Spotify only lists the songs of playlists you own or collaborate on.
    const readable = p.collaborative || (me !== null && p.owner && p.owner.id === me.id);
    return {
        kind: "playlist",
        key: p.uri,
        uri: p.uri,
        title: p.name,
        subtitle: "Playlist by " + owner,
        image: Format.imageOf(p.images, 64),
        meta: total === 1 ? "1 song" : total + " songs",
        play: total > 0 || !readable ? { context_uri: p.uri } : null,
        open: readable ? { kind: "playlist", id: p.id, title: p.name, uri: p.uri, image: Format.imageOf(p.images, 64) } : null
    };
}

function header(title) {
    return { kind: "header", key: "h:" + title, title: title };
}

// Plays a run of tracks as a list: Enter on row i starts there and the
// rest of the list follows.
function listPlay(uris, index) {
    return { uris: uris.slice(index, index + 100), offset: { position: 0 } };
}

function itemsOf(page) {
    return ((page && page.items) || []).filter(x => x);
}

function searchRows(body, me) {
    const rows = [];
    const songs = itemsOf(body.tracks);
    const uris = songs.map(t => t.uri);
    if (songs.length > 0)
        rows.push(header("Songs"), ...songs.map((t, i) => trackRow(t, listPlay(uris, i))));
    const artists = itemsOf(body.artists).slice(0, 3);
    if (artists.length > 0)
        rows.push(header("Artists"), ...artists.map(artistRow));
    const albums = itemsOf(body.albums).slice(0, 4);
    if (albums.length > 0)
        rows.push(header("Albums"), ...albums.map(albumRow));
    const lists = itemsOf(body.playlists).slice(0, 4);
    if (lists.length > 0)
        rows.push(header("Playlists"), ...lists.map(p => playlistRow(p, me)));
    return rows;
}

function recentRows(body) {
    const seen = {};
    const list = (body.items || []).map(i => i.track).filter(t => t && !seen[t.uri] && (seen[t.uri] = true));
    const uris = list.map(t => t.uri);
    const playable = list.filter(t => t.uri);
    return list.length > 0 ? [header("Recently played"), ...playable.map((t, i) => trackRow(t, listPlay(uris, i)))] : [];
}

function queueRows(body) {
    const rows = [];
    if (body.currently_playing) {
        const cur = trackRow(body.currently_playing, null);
        cur.queueable = false;
        rows.push(header("Now playing"), cur);
    }
    const upcoming = (body.queue || []).filter(t => t);
    if (upcoming.length > 0) {
        rows.push(header("Next up"));
        upcoming.forEach((t, i) => {
            const row = trackRow(t, { skip: i + 1 });
            row.key = t.uri + "#" + i;
            rows.push(row);
        });
    }
    return rows;
}

function deviceRow(d) {
    return {
        kind: "device",
        key: "d:" + d.id,
        deviceId: d.id,
        title: d.name,
        subtitle: d.is_active ? "Playing here" : (d.is_restricted ? "Can't be controlled" : d.type),
        meta: d.supports_volume && d.volume_percent !== null ? d.volume_percent + "%" : "",
        image: "",
        deviceType: d.type,
        active: d.is_active,
        play: d.is_restricted || d.is_active ? null : { device: d.id }
    };
}

function deviceRows(body) {
    return (body.devices || []).map(deviceRow);
}

// Liked songs play in the account's collection context.
function likedRows(body, me) {
    const owner = me ? me.id : "";
    const list = (body.items || []).map(i => i.track).filter(t => t);
    return list.map(t => trackRow(t, {
        context_uri: "spotify:user:" + owner + ":collection",
        offset: { uri: t.uri },
        // Older accounts reject the collection context; the
        // loaded songs as a plain list still play.
        fallback: listPlay(list.map(x => x.uri), list.indexOf(t))
    }));
}

// The page mapper for each paged kind, as load() and loadMore() share it.
// `meNow()` is the signed-in account now: playlists read it per page, liked
// songs keep the one known when the load started.
function pageMapper(kind, arg, meNow) {
    const meThen = meNow();
    return {
        playlists: body => itemsOf(body).map(p => playlistRow(p, meNow())),
        liked: body => likedRows(body, meThen),
        playlist: body => (body.items || []).map(i => i.item || i.track).filter(t => t && t.uri).map(t => trackRow(t, { context_uri: "spotify:playlist:" + arg.id, offset: { uri: t.uri } })),
        album: body => (body.items || []).filter(t => t && t.uri).map(t => trackRow(t, { context_uri: arg.uri, offset: { uri: t.uri } }, arg.image)),
        artist: body => itemsOf(body).map(albumRow)
    }[kind];
}
