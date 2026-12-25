// Mock Spotify playlist and device objects as Web API JSON.
.pragma library
.import "../catalog.js" as Catalog
.import "../state/large.js" as Large
.import "objects.js" as Objects

var catalogPlaylists = Objects.byId(Catalog.playlists);

function playlistDef(id) {
    var big = Large.peek();
    return catalogPlaylists[id] || (big && big.playlists[id]) || null;
}

// Whether Spotify lists the playlist's items: owned or collaborative.
function readable(p) {
    return p.owner === Catalog.me.id || p.collaborative;
}

// Spotify's cover for a playlist without its own: the 2x2 mosaic with four
// or more albums, else the first album's cover, none while empty. Generated
// playlists carry theirs in `cover`.
function playlistCover(p) {
    if (p.cover !== undefined) return p.cover;
    var albums = [];
    p.tracks.forEach(function (id) {
        var a = id.substring(0, id.lastIndexOf("-"));
        if (albums.indexOf(a) < 0) albums.push(a);
    });
    if (albums.length >= 4) return "playlist-" + p.id;
    return albums.length > 0 ? "album-" + albums[0] : "";
}

function playlistItem(id) {
    return {
        added_at: "2026-09-20T18:00:00Z",
        added_by: { id: Catalog.me.id, type: "user" },
        is_local: false,
        item: Objects.item(id),
    };
}

// A playlist; `full` adds the first items page of 100 (only when Spotify lists them).
function playlist(p, full) {
    var o = Objects.base("playlist", p.id, p.name);
    var u = Catalog.users[p.owner];
    o.collaborative = p.collaborative;
    o.public = !p.collaborative;
    o.description = "";
    o.snapshot_id = "mock-" + p.id;
    o.owner = { id: u.id, display_name: u.display_name, type: "user", uri: u.uri };
    o.images = Objects.images(playlistCover(p));
    o.items = { href: o.href + "/items", total: p.total || p.tracks.length };
    if (full && readable(p)) {
        o.items.items = p.tracks.slice(0, 100).map(playlistItem);
        o.items.limit = 100;
        o.items.offset = 0;
        o.items.next = p.tracks.length > 100 ? o.href + "/items?offset=100&limit=100" : null;
    }
    return o;
}

// A device as GET /me/player/devices lists it.
function device(d, activeId, volume) {
    var active = d.id === activeId;
    return {
        id: d.id,
        name: d.name,
        type: d.type,
        is_active: active,
        is_private_session: false,
        is_restricted: !!d.restricted,
        supports_volume: d.supportsVolume !== false,
        volume_percent: d.supportsVolume === false ? null : active ? volume : d.volume,
    };
}
