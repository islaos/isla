// Mock Spotify entity endpoints: playlists and their items, albums, artists, shows and episodes.
.pragma library
.import "../catalog.js" as Catalog
.import "../objects/objects.js" as Objects
.import "../objects/show-objects.js" as Shows
.import "../objects/playlist-objects.js" as Playlists
.import "../responses.js" as Responses
.import "../state/large.js" as Large
.import "library-routes.js" as Library

// GET /playlists/{id}: 404 for missing and gone (store.gonePlaylists) playlists.
function playlist(method, query, match) {
    var p = Playlists.playlistDef(match[1]);
    return p && !Library.gone(p.id)
        ? Responses.ok(Playlists.playlist(p, true))
        : Responses.error(404, "Resource not found");
}

// GET /playlists/{id}/items: 403 for playlists the user neither owns nor collaborates on.
function playlistItems(method, query, match) {
    var p = Playlists.playlistDef(match[1]);
    if (!p || Library.gone(p.id)) return Responses.error(404, "Resource not found");
    if (!Playlists.readable(p)) return Responses.error(403, "Forbidden");
    return Responses.badLimit(query, 50) || Responses.page(p.tracks, query, match[0], Playlists.playlistItem);
}

function album(method, query, match) {
    var a = Objects.album(match[1]);
    return a ? Responses.ok(a) : Responses.error(404, "Resource not found");
}

function albumTracks(method, query, match) {
    var a = Objects.album(match[1]);
    if (!a) return Responses.error(404, "Resource not found");
    return Responses.badLimit(query, 50) || Responses.page(a.tracks.items, query, match[0]);
}

function artist(method, query, match) {
    return Objects.artistDef(match[1])
        ? Responses.ok(Objects.artist(match[1]))
        : Responses.error(404, "Resource not found");
}

// GET /artists/{id}/albums: include_groups filters, limit at most 10 (the live account rejects 20).
function artistAlbums(method, query, match) {
    var bad = Responses.badLimit(query, 10);
    if (bad) return bad;
    var groups = String(query.include_groups || "album,single,compilation,appears_on").split(",");
    var big = Large.peek();
    var defs = Catalog.albumDefs.filter(function (d) {
        return d.artist === match[1];
    });
    var own = defs.concat((big && big.byArtist[match[1]]) || []).filter(function (d) {
        return groups.indexOf(d.type) >= 0;
    });
    return Responses.page(own, Object.assign({ limit: "10" }, query), match[0], function (d) {
        return Object.assign(Objects.albumSimple(d), { album_group: d.type });
    });
}

function show(method, query, match) {
    if (match[1] !== Catalog.show.id) return Responses.error(404, "Resource not found");
    var s = Shows.showSimple();
    var list = Catalog.episodes.map(function (e) {
        return Shows.episodeOf(e, true);
    });
    s.episodes = {
        href: s.href + "/episodes",
        items: list,
        limit: 50,
        offset: 0,
        total: list.length,
        next: null,
        previous: null,
    };
    return Responses.ok(s);
}

function showEpisodes(method, query, match) {
    if (match[1] !== Catalog.show.id) return Responses.error(404, "Resource not found");
    return (
        Responses.badLimit(query, 50) ||
        Responses.page(Catalog.episodes, query, match[0], function (e) {
            return Shows.episodeOf(e, true);
        })
    );
}
