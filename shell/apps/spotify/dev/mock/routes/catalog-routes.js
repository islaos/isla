// Mock Spotify catalog endpoints: search, the library (liked songs, saved albums, followed artists, playlists), albums, artists, shows and top items.
.pragma library
.import "../catalog.js" as Catalog
.import "../objects/objects.js" as Objects
.import "../objects/show-objects.js" as Shows
.import "../objects/playlist-objects.js" as Playlists
.import "../responses.js" as Responses
.import "../state/player-state.js" as State
.import "../state/large.js" as Large
.import "library-routes.js" as Library
.import "entity-routes.js" as Entities

// Search, top items, recently played and the queue only ever see the
// catalog; the large library (store.library "large", large.js) adds to the
// library lists and resolves through the album, artist and playlist routes.

// Accent and case insensitive, like Spotify's matching.
function fold(text) {
    return String(text || "")
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase();
}

function matches(text, q) {
    return fold(text).indexOf(q) >= 0;
}

function allAlbums() {
    return Catalog.albumDefs.map(Objects.albumSimple);
}

function allPlaylists() {
    return Catalog.playlists.map(function (p) {
        return Playlists.playlist(p, false);
    });
}

var searchers = {
    track: function (q) {
        return Objects.allTracks().filter(function (t) {
            return matches(
                t.name +
                    " " +
                    t.artists
                        .map(function (a) {
                            return a.name;
                        })
                        .join(" ") +
                    " " +
                    t.album.name,
                q
            );
        });
    },
    artist: function (q) {
        return Object.keys(Catalog.artists)
            .map(Objects.artist)
            .filter(function (a) {
                return matches(a.name, q);
            });
    },
    album: function (q) {
        return allAlbums().filter(function (a) {
            return matches(a.name + " " + a.artists[0].name, q);
        });
    },
    playlist: function (q) {
        var found = allPlaylists().filter(function (p) {
            return matches(p.name, q);
        });
        // The live API sometimes returns null entries here; so does the mock.
        if (found.length > 1) found.splice(1, 0, null);
        return found;
    },
    show: function (q) {
        var s = Shows.showSimple();
        return matches(s.name + " " + s.publisher, q) ? [s] : [];
    },
};

// GET /search: one result page per requested type; limit 5 by default, at most 10.
function search(method, query) {
    var q = fold(query.q);
    var limit = parseInt(query.limit || "5");
    var offset = parseInt(query.offset || "0");
    if (limit > 10 || limit < 1) return Responses.error(400, "Invalid limit");
    var res = {};
    String(query.type || "")
        .split(",")
        .forEach(function (type) {
            if (!searchers[type]) return;
            var items = searchers[type](q);
            var href = "https://api.spotify.com/v1/search?query=" + encodeURIComponent(query.q || "") + "&type=" + type;
            var next = offset + limit < items.length ? href + "&offset=" + (offset + limit) + "&limit=" + limit : null;
            res[type + "s"] = {
                href: href,
                items: items.slice(offset, offset + limit),
                limit: limit,
                offset: offset,
                total: items.length,
                next: next,
                previous: null,
            };
        });
    return Responses.ok(res);
}

function topTracks(method, query) {
    return Responses.badLimit(query, 50) || Responses.page(Catalog.topTracks, query, "/me/top/tracks", Objects.item);
}

function topArtists(method, query) {
    return (
        Responses.badLimit(query, 50) || Responses.page(Catalog.topArtists, query, "/me/top/artists", Objects.artist)
    );
}

function me() {
    return Responses.ok({
        id: Catalog.me.id,
        display_name: Catalog.me.display_name,
        type: "user",
        uri: Catalog.me.uri,
        images: [],
    });
}

// First match wins; handlers get (method, query, match, body).
var routes = [
    { pattern: /^\/me$/, handler: me },
    { pattern: /^\/search$/, handler: search },
    { pattern: /^\/me\/playlists$/, handler: Library.myPlaylists },
    { pattern: /^\/me\/tracks$/, handler: Library.likedTracks },
    { pattern: /^\/me\/albums$/, handler: Library.savedAlbums },
    { pattern: /^\/me\/following$/, handler: Library.following },
    { pattern: /^\/me\/library\/contains$/, handler: Library.libraryContains },
    { pattern: /^\/me\/library$/, handler: Library.libraryUpdate },
    { pattern: /^\/me\/top\/tracks$/, handler: topTracks },
    { pattern: /^\/me\/top\/artists$/, handler: topArtists },
    { pattern: /^\/playlists\/([^/]+)$/, handler: Entities.playlist },
    { pattern: /^\/playlists\/([^/]+)\/items$/, handler: Entities.playlistItems },
    { pattern: /^\/albums\/([^/]+)$/, handler: Entities.album },
    { pattern: /^\/albums\/([^/]+)\/tracks$/, handler: Entities.albumTracks },
    { pattern: /^\/artists\/([^/]+)$/, handler: Entities.artist },
    { pattern: /^\/artists\/([^/]+)\/albums$/, handler: Entities.artistAlbums },
    { pattern: /^\/shows\/([^/]+)$/, handler: Entities.show },
    { pattern: /^\/shows\/([^/]+)\/episodes$/, handler: Entities.showEpisodes },
];
