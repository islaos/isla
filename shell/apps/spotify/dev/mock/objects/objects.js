// Mock Spotify objects: the catalog's fixtures (and the large library's) as Web API JSON: artists, albums, tracks, shows, episodes, playlists, devices.
.pragma library
.import "../catalog.js" as Catalog
.import "../state/large.js" as Large
.import "object-base.js" as Base
.import "show-objects.js" as Shows

// Shapes follow the Web API after the February 2026 changes (playlist
// `items` instead of `tracks`). Covers are file:// URLs into covers/, in the
// two sizes Spotify's images arrays carry here (300 and 64).

var images = Base.images;
var link = Base.link;
var base = Base.base;

// The catalog's artist, else the large library's when built; lookups are maps.
function artistDef(key) {
    var big = Large.peek();
    return Catalog.artists[key] || (big && big.artists[key]) || null;
}

function artistSimple(key) {
    var a = artistDef(key);
    return base("artist", a.id, a.name);
}

function artist(key) {
    var a = artistDef(key);
    var o = artistSimple(key);
    o.images = images(a.cover || "artist-" + key);
    o.genres = a.genres.slice();
    return o;
}

var byId = Base.byId;

var catalogAlbums = byId(Catalog.albumDefs);

function albumDef(id) {
    var big = Large.peek();
    return catalogAlbums[id] || (big && big.albums[id]) || null;
}

function albumCover(def) {
    return images(def.cover || "album-" + def.id);
}

function albumSimple(def) {
    var o = base("album", def.id, def.name);
    o.album_type = def.type;
    o.total_tracks = def.tracks.length;
    o.release_date = String(def.year);
    o.release_date_precision = "year";
    o.images = albumCover(def);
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
    if (!simplified) {
        o.album = albumSimple(def);
    }
    return o;
}

function album(id) {
    var def = albumDef(id);
    if (!def) {
        return null;
    }
    var o = albumSimple(def);
    var list = def.tracks.map(function (t, i) {
        return trackOf(def, i, true);
    });
    o.label = "Isla Records";
    o.genres = [];
    o.tracks = {
        href: o.href + "/tracks",
        items: list,
        limit: 50,
        offset: 0,
        total: list.length,
        next: null,
        previous: null,
    };
    return o;
}

// A track or an episode by id (the mock's track keys, or an episode id).
function episodeById(id) {
    for (var e = 0; e < Catalog.episodes.length; e++) {
        if (Catalog.episodes[e].id === id) {
            return Shows.episodeOf(Catalog.episodes[e], false);
        }
    }
    return null;
}

function trackById(id) {
    var at = id ? id.lastIndexOf("-") : -1;
    if (at <= 0) {
        return null;
    }
    var def = albumDef(id.substring(0, at));
    var n = parseInt(id.substring(at + 1)) - 1;
    if (!def || !(n >= 0 && n < def.tracks.length)) {
        return null;
    }
    return trackOf(def, n, false);
}

function item(id) {
    return episodeById(id) || trackById(id);
}

function idOf(uri) {
    return String(uri || "")
        .split(":")
        .pop();
}

function allTracks() {
    var out = [];
    Catalog.albumDefs.forEach(function (def) {
        def.tracks.forEach(function (t, i) {
            out.push(trackOf(def, i, false));
        });
    });
    return out;
}
