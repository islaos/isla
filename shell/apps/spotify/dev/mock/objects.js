// Mock Spotify objects: the catalog's fixtures as Web API JSON (artists, albums, tracks, shows, episodes, playlists, devices).
.pragma library
.import "catalog.js" as Catalog

// Shapes follow the Web API after the February 2026 changes (playlist
// `items` instead of `tracks`). Covers are file:// URLs into covers/, in the
// two sizes Spotify's images arrays carry here (300 and 64).

var coverBase = Qt.resolvedUrl("covers/").toString().replace(/^qrc:|^qs:@\//, "file:///");

function images(name) {
    if (!name)
        return [];
    return [
        { url: coverBase + name + "-300.png", width: 300, height: 300 },
        { url: coverBase + name + "-64.png", width: 64, height: 64 }
    ];
}

function link(type, id) {
    return { href: "https://api.spotify.com/v1/" + type + "s/" + id, external_urls: { spotify: "https://open.spotify.com/" + type + "/" + id } };
}

function base(type, id, name) {
    var l = link(type, id);
    return { id: id, name: name, type: type, uri: "spotify:" + type + ":" + id, href: l.href, external_urls: l.external_urls };
}

function artistSimple(key) {
    var a = Catalog.artists[key];
    return base("artist", a.id, a.name);
}

function artist(key) {
    var o = artistSimple(key);
    o.images = images("artist-" + key);
    o.genres = Catalog.artists[key].genres.slice();
    return o;
}

function albumDef(id) {
    for (var i = 0; i < Catalog.albumDefs.length; i++)
        if (Catalog.albumDefs[i].id === id)
            return Catalog.albumDefs[i];
    return null;
}

function albumSimple(def) {
    var o = base("album", def.id, def.name);
    o.album_type = def.type;
    o.total_tracks = def.tracks.length;
    o.release_date = String(def.year);
    o.release_date_precision = "year";
    o.images = images("album-" + def.id);
    o.artists = [artistSimple(def.artist)];
    return o;
}

function ms(entry) {
    return (entry[1] * 60 + entry[2]) * 1000;
}

// A track; `simplified` drops the album (album and album tracks endpoints).
function trackOf(def, index, simplified) {
    var id = def.id + "-" + (index + 1);
    var o = base("track", id, def.tracks[index][0]);
    o.duration_ms = ms(def.tracks[index]);
    o.track_number = index + 1;
    o.disc_number = 1;
    o.explicit = false;
    o.is_local = false;
    o.is_playable = true;
    o.artists = (Catalog.features[id] || [def.artist]).map(artistSimple);
    if (!simplified)
        o.album = albumSimple(def);
    return o;
}

function album(id) {
    var def = albumDef(id);
    if (!def)
        return null;
    var o = albumSimple(def);
    var list = def.tracks.map(function (t, i) { return trackOf(def, i, true); });
    o.label = "Isla Records";
    o.genres = [];
    o.tracks = { href: o.href + "/tracks", items: list, limit: 50, offset: 0, total: list.length, next: null, previous: null };
    return o;
}

function showSimple() {
    var s = Catalog.show;
    var o = base("show", s.id, s.name);
    o.publisher = s.publisher;
    o.description = s.description;
    o.media_type = "audio";
    o.total_episodes = Catalog.episodes.length;
    o.images = images("show-" + s.id);
    return o;
}

function episodeOf(e, simplified) {
    var o = base("episode", e.id, e.name);
    o.description = e.description;
    o.duration_ms = e.durationMs;
    o.release_date = e.releaseDate;
    o.release_date_precision = "day";
    o.images = images("show-" + Catalog.show.id);
    o.is_playable = true;
    o.language = "pt-BR";
    if (!simplified)
        o.show = showSimple();
    return o;
}

// A track or an episode by id (the mock's track keys, or an episode id).
function item(id) {
    for (var e = 0; e < Catalog.episodes.length; e++)
        if (Catalog.episodes[e].id === id)
            return episodeOf(Catalog.episodes[e], false);
    var at = id ? id.lastIndexOf("-") : -1;
    var def = at > 0 ? albumDef(id.substring(0, at)) : null;
    var n = at > 0 ? parseInt(id.substring(at + 1)) - 1 : -1;
    return def && n >= 0 && n < def.tracks.length ? trackOf(def, n, false) : null;
}

function idOf(uri) {
    return String(uri || "").split(":").pop();
}

function allTracks() {
    var out = [];
    Catalog.albumDefs.forEach(function (def) {
        def.tracks.forEach(function (t, i) { out.push(trackOf(def, i, false)); });
    });
    return out;
}

function playlistDef(id) {
    for (var i = 0; i < Catalog.playlists.length; i++)
        if (Catalog.playlists[i].id === id)
            return Catalog.playlists[i];
    return null;
}

// Whether Spotify lists the playlist's items: owned or collaborative.
function readable(p) {
    return p.owner === Catalog.me.id || p.collaborative;
}

// Spotify's cover for a playlist without its own: the 2x2 mosaic with four
// or more albums, else the first album's cover, none while empty.
function playlistCover(p) {
    var albums = [];
    p.tracks.forEach(function (id) {
        var a = id.substring(0, id.lastIndexOf("-"));
        if (albums.indexOf(a) < 0)
            albums.push(a);
    });
    if (albums.length >= 4)
        return "playlist-" + p.id;
    return albums.length > 0 ? "album-" + albums[0] : "";
}

function playlistItem(id) {
    return { added_at: "2026-09-20T18:00:00Z", added_by: { id: Catalog.me.id, type: "user" }, is_local: false, item: item(id) };
}

// A playlist; `full` adds the items page (only when Spotify lists them).
function playlist(p, full) {
    var o = base("playlist", p.id, p.name);
    var u = Catalog.users[p.owner];
    o.collaborative = p.collaborative;
    o.public = !p.collaborative;
    o.description = "";
    o.snapshot_id = "mock-" + p.id;
    o.owner = { id: u.id, display_name: u.display_name, type: "user", uri: u.uri };
    o.images = images(playlistCover(p));
    o.items = { href: o.href + "/items", total: p.total || p.tracks.length };
    if (full && readable(p)) {
        o.items.items = p.tracks.map(playlistItem);
        o.items.limit = 100;
        o.items.offset = 0;
        o.items.next = null;
    }
    return o;
}

// A device as GET /me/player/devices lists it.
function device(d, activeId, volume) {
    var active = d.id === activeId;
    return {
        id: d.id, name: d.name, type: d.type, is_active: active, is_private_session: false, is_restricted: !!d.restricted,
        supports_volume: d.supportsVolume !== false, volume_percent: d.supportsVolume === false ? null : active ? volume : d.volume
    };
}
