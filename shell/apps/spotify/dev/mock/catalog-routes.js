// Mock Spotify catalog endpoints: search, playlists, albums, artists, library.
.pragma library
.import "catalog.js" as Catalog
.import "responses.js" as Responses

function matches(text, q) {
    return text.toLowerCase().indexOf(q) >= 0;
}

function trackItem(t) {
    return { added_at: "2026-01-01T00:00:00Z", track: t };
}

function playlistItem(t) {
    return { added_at: "2026-01-01T00:00:00Z", item: t };
}

function playlistSummary(p) {
    return Catalog.playlistObj(p, false);
}

var searchers = {
    track: function (q) {
        return Catalog.tracks.filter(function (t) {
            return matches(t.name, q) || matches(t.artists[0].name, q) || matches(t.album.name, q);
        });
    },
    artist: function (q) {
        return Object.keys(Catalog.artists).map(Catalog.artistObj).filter(function (a) { return matches(a.name, q); });
    },
    album: function (q) {
        return Catalog.albumDefs.map(function (d) { return Catalog.albums[d.id]; }).filter(function (a) {
            return matches(a.name, q) || matches(a.artists[0].name, q);
        });
    },
    playlist: function (q) {
        var found = Catalog.playlists.filter(function (p) { return matches(p.name, q); }).map(playlistSummary);
        // The live API sometimes returns null entries here; so does the mock.
        if (found.length > 0)
            found.splice(1, 0, null);
        return found;
    }
};

// GET /search: one unpaged result list per requested type, at most 10 each.
function search(method, query) {
    var q = (query.q || "").toLowerCase();
    var limit = parseInt(query.limit || "5");
    if (limit > 10)
        return Responses.error(400, "Invalid limit");
    var types = (query.type || "").split(",");
    var res = {};
    ["track", "artist", "album", "playlist"].forEach(function (type) {
        if (types.indexOf(type) < 0)
            return;
        var items = searchers[type](q);
        res[type + "s"] = { href: "", items: items.slice(0, limit), limit: limit, offset: 0, total: items.length, next: null };
    });
    return Responses.ok(res);
}

function myPlaylists(method, query) {
    return Responses.page(Catalog.playlists, query, "/me/playlists", playlistSummary);
}

function likedTracks(method, query) {
    return Responses.page(Catalog.liked, query, "/me/tracks", trackItem);
}

function libraryContains(method, query) {
    var uris = (query.uris || "").split(",");
    return Responses.ok(uris.map(function (u) { return Catalog.liked.indexOf(Catalog.trackByUri(u)) >= 0; }));
}

// PUT likes the tracks in `query.uris`, DELETE unlikes them.
function libraryUpdate(method, query) {
    (query.uris || "").split(",").forEach(function (u) {
        var t = Catalog.trackByUri(u);
        var at = Catalog.liked.indexOf(t);
        if (method === "PUT" && t && at < 0)
            Catalog.liked.unshift(t);
        if (method === "DELETE" && at >= 0)
            Catalog.liked.splice(at, 1);
    });
    return Responses.ok(null);
}

function playlistItems(method, query, match) {
    var pl = Catalog.playlistById(match[1]);
    if (!pl)
        return Responses.error(404, "Not found");
    if (!Catalog.canReadItems(pl))
        return Responses.error(403, "Forbidden");
    return Responses.page(pl.tracks, query, match[0], playlistItem);
}

function albumTracks(method, query, match) {
    var list = Catalog.albumTracks(match[1]).map(function (t) {
        var copy = JSON.parse(JSON.stringify(t));
        delete copy.album;
        return copy;
    });
    return Responses.page(list, query, match[0]);
}

function artistAlbums(method, query, match) {
    var own = Catalog.albumDefs.filter(function (d) { return d.artist === match[1]; }).map(function (d) { return Catalog.albums[d.id]; });
    return Responses.page(own, query, match[0]);
}
