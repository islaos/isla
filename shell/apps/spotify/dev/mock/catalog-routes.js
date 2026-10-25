// Mock Spotify catalog endpoints: search, the library (liked songs, saved albums, followed artists, playlists), albums, artists, shows and top items.
.pragma library
.import "catalog.js" as Catalog
.import "objects.js" as Objects
.import "responses.js" as Responses
.import "player-state.js" as State
.import "large.js" as Large

// Search, top items, recently played and the queue only ever see the
// catalog; the large library (store.library "large", large.js) adds to the
// library lists and resolves through the album, artist and playlist routes.

// Accent and case insensitive, like Spotify's matching.
function fold(text) {
    return String(text || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
}

function matches(text, q) {
    return fold(text).indexOf(q) >= 0;
}

function allAlbums() {
    return Catalog.albumDefs.map(Objects.albumSimple);
}

function allPlaylists() {
    return Catalog.playlists.map(function (p) { return Objects.playlist(p, false); });
}

var searchers = {
    track: function (q) {
        return Objects.allTracks().filter(function (t) {
            return matches(t.name + " " + t.artists.map(function (a) { return a.name; }).join(" ") + " " + t.album.name, q);
        });
    },
    artist: function (q) {
        return Object.keys(Catalog.artists).map(Objects.artist).filter(function (a) { return matches(a.name, q); });
    },
    album: function (q) {
        return allAlbums().filter(function (a) { return matches(a.name + " " + a.artists[0].name, q); });
    },
    playlist: function (q) {
        var found = allPlaylists().filter(function (p) { return matches(p.name, q); });
        // The live API sometimes returns null entries here; so does the mock.
        if (found.length > 1)
            found.splice(1, 0, null);
        return found;
    },
    show: function (q) {
        var s = Objects.showSimple();
        return matches(s.name + " " + s.publisher, q) ? [s] : [];
    }
};

// GET /search: one result page per requested type; limit 5 by default, at most 10.
function search(method, query) {
    var q = fold(query.q);
    var limit = parseInt(query.limit || "5");
    var offset = parseInt(query.offset || "0");
    if (limit > 10 || limit < 1)
        return Responses.error(400, "Invalid limit");
    var res = {};
    String(query.type || "").split(",").forEach(function (type) {
        if (!searchers[type])
            return;
        var items = searchers[type](q);
        var href = "https://api.spotify.com/v1/search?query=" + encodeURIComponent(query.q || "") + "&type=" + type;
        var next = offset + limit < items.length ? href + "&offset=" + (offset + limit) + "&limit=" + limit : null;
        res[type + "s"] = { href: href, items: items.slice(offset, offset + limit), limit: limit, offset: offset, total: items.length, next: next, previous: null };
    });
    return Responses.ok(res);
}

// The large library when the store uses it (built on first use), else null.
function large() {
    return State.store.library === "large" ? Large.data() : null;
}

function gone(id) {
    return State.store.gonePlaylists.indexOf(id) >= 0;
}

function myPlaylists(method, query) {
    var big = large();
    var defs = (big ? Catalog.playlists.concat(big.playlistList) : Catalog.playlists).filter(function (p) { return !gone(p.id); });
    return Responses.badLimit(query, 50) || Responses.page(defs, query, "/me/playlists", function (p) { return Objects.playlist(p, false); });
}

// When a liked song was saved: this session, the catalog's date, the large library's.
function likedAt(id) {
    var big = Large.peek();
    return State.store.likedAt[id] || Catalog.likedAdded[id] || (big && big.likedAt[id]) || "2026-09-20T18:00:00Z";
}

function likedTracks(method, query) {
    return Responses.badLimit(query, 50) || Responses.page(State.store.likedList, query, "/me/tracks", function (id) {
        return { added_at: likedAt(id), track: Objects.item(id) };
    });
}

// GET /me/albums: items { added_at, album }, newest first.
function savedAlbums(method, query) {
    var big = large();
    var list = big ? Catalog.savedAlbums.concat(big.saved) : Catalog.savedAlbums;
    return Responses.badLimit(query, 50) || Responses.page(list, query, "/me/albums", function (e) {
        return { added_at: e[1], album: Objects.album(e[0]) };
    });
}

// GET /me/following?type=artist: cursor paged by the last item's id, in follow order.
function following(method, query) {
    if (query.type !== "artist")
        return Responses.error(400, "Invalid type");
    var bad = Responses.badLimit(query, 50);
    if (bad)
        return bad;
    var big = large();
    var ids = big ? Catalog.followed.concat(big.followed) : Catalog.followed;
    var limit = parseInt(query.limit || "20");
    var start = query.after ? ids.indexOf(query.after) + 1 : 0;
    var slice = ids.slice(start, start + limit);
    var url = "https://api.spotify.com/v1/me/following?type=artist";
    var after = start + limit < ids.length && slice.length ? slice[slice.length - 1] : null;
    return Responses.ok({ artists: {
        href: url + (query.after ? "&after=" + query.after : "") + "&limit=" + limit, items: slice.map(Objects.artist), limit: limit,
        next: after ? url + "&after=" + after + "&limit=" + limit : null, cursors: { after: after }, total: ids.length
    } });
}

function isSaved(uri) {
    var id = Objects.idOf(uri);
    return id === State.store.track ? State.store.liked : State.store.likedList.indexOf(id) >= 0;
}

// GET /me/library/contains?uris=: one flag per uri.
function libraryContains(method, query) {
    return Responses.ok(String(query.uris || "").split(",").map(isSaved));
}

// PUT saves the items in `uris` (dated now), DELETE removes them.
function libraryUpdate(method, query) {
    var s = State.store;
    String(query.uris || "").split(",").forEach(function (uri) {
        var id = Objects.idOf(uri);
        var at = s.likedList.indexOf(id);
        if (id === s.track)
            s.liked = method === "PUT";
        if (method === "PUT" && at < 0 && uri.indexOf(":track:") > 0) {
            s.likedList.unshift(id);
            s.likedAt[id] = new Date().toISOString().replace(/\.\d+Z$/, "Z");
        }
        if (method === "DELETE" && at >= 0)
            s.likedList.splice(at, 1);
    });
    return Responses.ok(null);
}

// GET /playlists/{id}: 404 for missing and gone (store.gonePlaylists) playlists.
function playlist(method, query, match) {
    var p = Objects.playlistDef(match[1]);
    return p && !gone(p.id) ? Responses.ok(Objects.playlist(p, true)) : Responses.error(404, "Resource not found");
}

// GET /playlists/{id}/items: 403 for playlists the user neither owns nor collaborates on.
function playlistItems(method, query, match) {
    var p = Objects.playlistDef(match[1]);
    if (!p || gone(p.id))
        return Responses.error(404, "Resource not found");
    if (!Objects.readable(p))
        return Responses.error(403, "Forbidden");
    return Responses.badLimit(query, 50) || Responses.page(p.tracks, query, match[0], Objects.playlistItem);
}

function album(method, query, match) {
    var a = Objects.album(match[1]);
    return a ? Responses.ok(a) : Responses.error(404, "Resource not found");
}

function albumTracks(method, query, match) {
    var a = Objects.album(match[1]);
    if (!a)
        return Responses.error(404, "Resource not found");
    return Responses.badLimit(query, 50) || Responses.page(a.tracks.items, query, match[0]);
}

function artist(method, query, match) {
    return Objects.artistDef(match[1]) ? Responses.ok(Objects.artist(match[1])) : Responses.error(404, "Resource not found");
}

// GET /artists/{id}/albums: include_groups filters, limit at most 10 (the live account rejects 20).
function artistAlbums(method, query, match) {
    var bad = Responses.badLimit(query, 10);
    if (bad)
        return bad;
    var groups = String(query.include_groups || "album,single,compilation,appears_on").split(",");
    var big = Large.peek();
    var defs = Catalog.albumDefs.filter(function (d) { return d.artist === match[1]; });
    var own = defs.concat(big && big.byArtist[match[1]] || []).filter(function (d) { return groups.indexOf(d.type) >= 0; });
    return Responses.page(own, Object.assign({ limit: "10" }, query), match[0], function (d) {
        return Object.assign(Objects.albumSimple(d), { album_group: d.type });
    });
}

function show(method, query, match) {
    if (match[1] !== Catalog.show.id)
        return Responses.error(404, "Resource not found");
    var s = Objects.showSimple();
    var list = Catalog.episodes.map(function (e) { return Objects.episodeOf(e, true); });
    s.episodes = { href: s.href + "/episodes", items: list, limit: 50, offset: 0, total: list.length, next: null, previous: null };
    return Responses.ok(s);
}

function showEpisodes(method, query, match) {
    if (match[1] !== Catalog.show.id)
        return Responses.error(404, "Resource not found");
    return Responses.badLimit(query, 50) || Responses.page(Catalog.episodes, query, match[0], function (e) { return Objects.episodeOf(e, true); });
}

function topTracks(method, query) {
    return Responses.badLimit(query, 50) || Responses.page(Catalog.topTracks, query, "/me/top/tracks", Objects.item);
}

function topArtists(method, query) {
    return Responses.badLimit(query, 50) || Responses.page(Catalog.topArtists, query, "/me/top/artists", Objects.artist);
}

function me() {
    return Responses.ok({ id: Catalog.me.id, display_name: Catalog.me.display_name, type: "user", uri: Catalog.me.uri, images: [] });
}

// First match wins; handlers get (method, query, match, body).
var routes = [
    { pattern: /^\/me$/, handler: me },
    { pattern: /^\/search$/, handler: search },
    { pattern: /^\/me\/playlists$/, handler: myPlaylists },
    { pattern: /^\/me\/tracks$/, handler: likedTracks },
    { pattern: /^\/me\/albums$/, handler: savedAlbums },
    { pattern: /^\/me\/following$/, handler: following },
    { pattern: /^\/me\/library\/contains$/, handler: libraryContains },
    { pattern: /^\/me\/library$/, handler: libraryUpdate },
    { pattern: /^\/me\/top\/tracks$/, handler: topTracks },
    { pattern: /^\/me\/top\/artists$/, handler: topArtists },
    { pattern: /^\/playlists\/([^/]+)$/, handler: playlist },
    { pattern: /^\/playlists\/([^/]+)\/items$/, handler: playlistItems },
    { pattern: /^\/albums\/([^/]+)$/, handler: album },
    { pattern: /^\/albums\/([^/]+)\/tracks$/, handler: albumTracks },
    { pattern: /^\/artists\/([^/]+)$/, handler: artist },
    { pattern: /^\/artists\/([^/]+)\/albums$/, handler: artistAlbums },
    { pattern: /^\/shows\/([^/]+)$/, handler: show },
    { pattern: /^\/shows\/([^/]+)\/episodes$/, handler: showEpisodes }
];
