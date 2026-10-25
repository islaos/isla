// Mock Spotify's large library (ISLA_SPOTIFY_MOCK_LIBRARY=large): thousands of generated liked songs, artists, albums and playlists.
.pragma library
.import "catalog.js" as Catalog

// Invented names only, from Portuguese and English flavoured syllables,
// with accented, digit, symbol, lowercase and non-Latin starts so A to Z
// indexing sees every bucket. Deterministic: a seeded PRNG (mulberry32),
// never Math.random. Built once on first use (data()); the default library
// never builds it. Covers reuse the files in covers/, picked by a hash of
// the id. Track ids follow the catalog's `<album id>-<number>`. Generated
// items stay out of search, top items, recently played and the queue.

var counts = { artists: 315, albums: 800, liked: 4988, saved: 236, playlists: 120, archive: 1200 };

var built = null;

function prng(seed) {
    var a = seed >>> 0;
    return function () {
        a = (a + 0x6d2b79f5) >>> 0;
        var t = Math.imul(a ^ (a >>> 15), a | 1);
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
}

function pick(r, list) {
    return list[Math.floor(r() * list.length)];
}

function between(r, lo, hi) {
    return lo + Math.floor(r() * (hi - lo + 1));
}

// FNV-1a, to pick a cover from an id.
function hash(text) {
    var h = 2166136261;
    for (var i = 0; i < text.length; i++)
        h = Math.imul(h ^ text.charCodeAt(i), 16777619);
    return h >>> 0;
}

var albumCovers = Catalog.albumDefs.map(function (d) { return "album-" + d.id; });
var artistCovers = Object.keys(Catalog.artists).map(function (k) { return "artist-" + k; });
var playlistCovers = ["playlist-corrida", "playlist-descobertas", "playlist-estrada"].concat(albumCovers);

function cover(list, id) {
    return list[hash(id) % list.length];
}

var syllables = ["ma", "ré", "lu", "na", "ca", "ti", "so", "ra", "vi", "do", "ba", "ri", "ju", "pe", "ta", "lo", "ne",
    "sa", "gu", "fe", "mi", "bra", "cho", "vê", "rão", "lha", "nho", "ze", "mor", "len", "ash", "fel", "win", "dra",
    "kel", "tor", "bry", "ston", "vale", "mere", "quil", "hart", "ven", "rid", "sel", "thorn", "wyn"];
var nouns = ["Noite", "Rio", "Vento", "Luz", "Mar", "Casa", "Sombra", "Serra", "Chuva", "Fog", "River", "Glass", "Ember",
    "Static", "Harbor", "Lantern", "Velvet", "Hollow", "Signal", "Tide"];
var accented = ["Água", "Éter", "Ímã", "Óleo", "Último", "Árvore", "Êxodo", "Ícone", "Úmido", "Ônibus"];
var digits = ["1999", "7", "24 Horas", "3 da Manhã", "88", "2 Luas", "40 Graus", "101"];
var symbols = ["& ", "# ", "+ ", "... ", "(lado b) "];
var genres = ["indie", "MPB", "folk", "synthwave", "ambient", "bossa", "art pop", "eletrônica", "dream pop", "rock regional"];
// Every 24th generated artist, from the 12th on: the starts a name index must handle.
var specialArtists = ["Élan Norte", "Órbita Clara", "Ícaro Lume", "Ângela Vira", "Úrsula Mareante", "3 Marias", "99 Luas",
    "&Co", "ventania mansa", "lua torta", "ハル", "ミナト", "Øster Vale"];

function cap(w) {
    return w.charAt(0).toUpperCase() + w.slice(1);
}

function word(r) {
    var w = "";
    for (var n = between(r, 2, 3); n > 0; n--)
        w += pick(r, syllables);
    return w;
}

// A song or album title; a few start with an accent, a digit, a symbol or lowercase.
function title(r) {
    var roll = r();
    var plain = roll < 0.5 ? pick(r, nouns) + " " + cap(word(r)) : cap(word(r)) + (r() < 0.5 ? " " + pick(r, nouns) : "");
    if (roll < 0.06)
        return pick(r, accented) + " " + word(r);
    if (roll < 0.1)
        return pick(r, digits) + " " + cap(word(r));
    if (roll < 0.13)
        return pick(r, symbols) + cap(word(r));
    return roll < 0.17 ? plain.toLowerCase() : plain;
}

function artistName(r) {
    var roll = r();
    if (roll < 0.12)
        return "Os " + cap(word(r)) + "s";
    if (roll < 0.2)
        return "The " + cap(word(r)) + "s";
    return cap(word(r)) + " " + cap(word(r));
}

function playlistName(r) {
    var roll = r();
    if (roll < 0.2)
        return "Mix " + cap(word(r));
    if (roll < 0.35)
        return cap(word(r)) + " " + between(r, 2015, 2026);
    if (roll < 0.45)
        return "para " + word(r);
    return title(r);
}

// Artists in follow order (generation order, not by name).
function makeArtists(r) {
    var map = {};
    var order = [];
    for (var i = 0; i < counts.artists; i++) {
        var id = "ga-" + (i + 1);
        var special = i % 24 === 11 ? specialArtists[(i - 11) / 24] : "";
        map[id] = { id: id, name: special || artistName(r), genres: [pick(r, genres)], cover: cover(artistCovers, id) };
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
        var def = { id: id, name: title(r), artist: pick(r, artistIds), year: between(r, 1998, 2026),
            type: single ? "single" : "album", cover: cover(albumCovers, id), tracks: [] };
        for (var n = single ? 1 : between(r, 6, 13); n > 0; n--) {
            def.tracks.push([single ? def.name : title(r), between(r, 2, 6), between(r, 0, 59)]);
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
        var size = archive ? counts.archive : between(r, 0, 60);
        var tracks = [];
        for (var k = 0; k < size; k++)
            tracks.push(pool[(at + k) % pool.length]);
        at += size;
        var p = { id: id, name: archive ? "Arquivo 2019" : playlistName(r), owner: Catalog.me.id, collaborative: false,
            tracks: tracks, cover: size > 0 ? cover(playlistCovers, id) : "" };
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
    if (built)
        return built;
    var r = prng(20191);
    var artists = makeArtists(r);
    var albums = makeAlbums(r, artists.order);
    var liked = shuffle(r, albums.tracks).slice(0, counts.liked);
    var likedDates = dates(r, liked.length, Date.UTC(2025, 4, 30, 21, 12, 7), 6, 22);
    var likedAt = {};
    liked.forEach(function (id, i) { likedAt[id] = likedDates[i]; });
    var savedIds = shuffle(r, Object.keys(albums.map)).slice(0, counts.saved);
    var savedDates = dates(r, savedIds.length, Date.UTC(2026, 0, 30, 19, 4, 11), 168, 408);
    var playlists = makePlaylists(r, shuffle(r, albums.tracks));
    built = {
        artists: artists.map, followed: artists.order, albums: albums.map, byArtist: albums.byArtist,
        liked: liked, likedAt: likedAt, saved: savedIds.map(function (id, i) { return [id, savedDates[i]]; }),
        playlists: playlists.map, playlistList: playlists.list
    };
    return built;
}

// The library if already built, else null: lookups never build it.
function peek() {
    return built;
}
