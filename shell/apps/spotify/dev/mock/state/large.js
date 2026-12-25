// Mock Spotify's large library (ISLA_SPOTIFY_MOCK_LIBRARY=large): thousands of generated liked songs, artists, albums and playlists.
.pragma library
.import "../catalog.js" as Catalog
.import "large-names.js" as Names

// Invented names only, from Portuguese and English flavoured syllables,
// with accented, digit, symbol, lowercase and non-Latin starts so A to Z
// indexing sees every bucket. Deterministic: a seeded PRNG (mulberry32),
// never Math.random. Built once on first use (data()); the default library
// never builds it. Covers reuse the files in covers/, picked by a hash of
// the id. Track ids follow the catalog's `<album id>-<number>`. Generated
// items stay out of search, top items, recently played and the queue.

var counts = { artists: 315, albums: 800, liked: 4988, saved: 236, playlists: 120, archive: 1200 };

var built = null;

var albumCovers = Catalog.albumDefs.map(function (d) {
    return "album-" + d.id;
});
var artistCovers = Object.keys(Catalog.artists).map(function (k) {
    return "artist-" + k;
});
var playlistCovers = ["playlist-corrida", "playlist-descobertas", "playlist-estrada"].concat(albumCovers);

function cover(list, id) {
    return list[Names.hash(id) % list.length];
}

// Artists in follow order (generation order, not by name).
function makeArtists(r) {
    var map = {};
    var order = [];
    for (var i = 0; i < counts.artists; i++) {
        var id = "ga-" + (i + 1);
        var special = i % 24 === 11 ? Names.specialArtists[(i - 11) / 24] : "";
        map[id] = {
            id: id,
            name: special || Names.artistName(r),
            genres: [Names.pick(r, Names.genres)],
            cover: cover(artistCovers, id),
        };
        order.push(id);
    }
    return { map: map, order: order };
}

// Albums and singles by the generated artists; `tracks` lists every track id.
function makeAlbums(r, artistIds) {
    var map = {};
    var byArtist = {};
    var tracks = [];
    for (var i = 0; i < counts.albums; i++) {
        var id = "gl-" + (i + 1);
        var single = r() < 0.15;
        var def = {
            id: id,
            name: Names.title(r),
            artist: Names.pick(r, artistIds),
            year: Names.between(r, 1998, 2026),
            type: single ? "single" : "album",
            cover: cover(albumCovers, id),
            tracks: [],
        };
        for (var n = single ? 1 : Names.between(r, 6, 13); n > 0; n--) {
            def.tracks.push([single ? def.name : Names.title(r), Names.between(r, 2, 6), Names.between(r, 0, 59)]);
            tracks.push(id + "-" + def.tracks.length);
        }
        map[id] = def;
        (byArtist[def.artist] = byArtist[def.artist] || []).push(def);
    }
    return { map: map, byArtist: byArtist, tracks: tracks };
}

// A shuffled copy (Fisher-Yates).
function shuffle(r, list) {
    var out = list.slice();
    for (var i = out.length - 1; i > 0; i--) {
        var j = Math.floor(r() * (i + 1));
        var t = out[i];
        out[i] = out[j];
        out[j] = t;
    }
    return out;
}

function iso(ms) {
    return new Date(ms).toISOString().replace(/\.\d+Z$/, "Z");
}

// `count` ISO dates going back from `start`, each `minHours` to `maxHours` before the last.
function dates(r, count, start, minHours, maxHours) {
    var out = [];
    var t = start;
    for (var i = 0; i < count; i++) {
        out.push(iso(t));
        t -= Math.round((minHours + r() * (maxHours - minHours)) * 3600) * 1000;
    }
    return out;
}

// Playlists the account owns; the 38th is `arquivo` ("Arquivo 2019", 1,200 songs).
function makePlaylists(r, pool) {
    var list = [];
    var map = {};
    var at = 0;
    for (var i = 0; i < counts.playlists; i++) {
        var archive = i === 37;
        var id = archive ? "arquivo" : "gp-" + (i + 1);
        var size = archive ? counts.archive : Names.between(r, 0, 60);
        var tracks = [];
        for (var k = 0; k < size; k++) tracks.push(pool[(at + k) % pool.length]);
        at += size;
        var p = {
            id: id,
            name: archive ? "Arquivo 2019" : Names.playlistName(r),
            owner: Catalog.me.id,
            collaborative: false,
            tracks: tracks,
            cover: size > 0 ? cover(playlistCovers, id) : "",
        };
        list.push(p);
        map[id] = p;
    }
    return { list: list, map: map };
}

// The generated library, built on the first call:
//   artists, albums, playlists   id -> def (catalog shapes, plus `cover`)
//   followed, liked              ids in API order;  likedAt   track id -> added_at
//   saved                        [album id, added_at];  byArtist   artist id -> [album defs]
//   playlistList                 playlist defs in the account's order
function data() {
    if (built) return built;
    var r = Names.prng(20191);
    var artists = makeArtists(r);
    var albums = makeAlbums(r, artists.order);
    var liked = shuffle(r, albums.tracks).slice(0, counts.liked);
    var likedDates = dates(r, liked.length, Date.UTC(2025, 4, 30, 21, 12, 7), 6, 22);
    var likedAt = {};
    liked.forEach(function (id, i) {
        likedAt[id] = likedDates[i];
    });
    var savedIds = shuffle(r, Object.keys(albums.map)).slice(0, counts.saved);
    var savedDates = dates(r, savedIds.length, Date.UTC(2026, 0, 30, 19, 4, 11), 168, 408);
    var playlists = makePlaylists(r, shuffle(r, albums.tracks));
    built = {
        artists: artists.map,
        followed: artists.order,
        albums: albums.map,
        byArtist: albums.byArtist,
        liked: liked,
        likedAt: likedAt,
        saved: savedIds.map(function (id, i) {
            return [id, savedDates[i]];
        }),
        playlists: playlists.map,
        playlistList: playlists.list,
    };
    return built;
}

// The library if already built, else null: lookups never build it.
function peek() {
    return built;
}
