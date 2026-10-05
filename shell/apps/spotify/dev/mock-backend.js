// In-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1.
.pragma library
.import "mock/catalog.js" as Catalog
.import "mock/responses.js" as Responses
.import "mock/player-state.js" as PlayerState
.import "mock/player-routes.js" as PlayerRoutes
.import "mock/catalog-routes.js" as CatalogRoutes

// An in-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1
// or by the dev harness. It answers the same paths with the same JSON shapes
// (post February 2026: playlist `items`, search limit capped at 10), so the
// service's normalizers and the views run exactly as they would live.
//
// `scenario` picks the account situation:
//   playing    a device is active and music plays
//   paused     same, paused
//   idle       devices exist but nothing is active (GET /me/player is 204)
//   noDevice   no device at all; play answers 404 NO_ACTIVE_DEVICE
//   premium    player commands answer 403 PREMIUM_REQUIRED
//
// The fixtures live in mock/catalog.js, the playback state in
// mock/player-state.js; mock/*-routes.js answer the requests.

function me() {
    return Responses.ok(Catalog.me);
}

// First match wins; handlers get (method, query, match, body).
var routes = [
    { pattern: /^\/me$/, handler: me },
    { pattern: /^\/me\/player/, handler: function (method, query, match, body) {
        return PlayerRoutes.handle(method, match.input, query, body);
    } },
    { pattern: /^\/search$/, handler: CatalogRoutes.search },
    { pattern: /^\/me\/playlists$/, handler: CatalogRoutes.myPlaylists },
    { pattern: /^\/me\/tracks$/, handler: CatalogRoutes.likedTracks },
    { pattern: /^\/me\/library\/contains$/, handler: CatalogRoutes.libraryContains },
    { pattern: /^\/me\/library$/, handler: CatalogRoutes.libraryUpdate },
    { pattern: /^\/playlists\/([^/]+)\/items$/, handler: CatalogRoutes.playlistItems },
    { pattern: /^\/albums\/([^/]+)\/tracks$/, handler: CatalogRoutes.albumTracks },
    { pattern: /^\/artists\/([^/]+)\/albums$/, handler: CatalogRoutes.artistAlbums }
];

function setScenario(name) {
    PlayerState.setScenario(name);
}

function handle(method, path, query, body) {
    query = query || {};
    for (var i = 0; i < routes.length; i++) {
        var m = path.match(routes[i].pattern);
        if (m)
            return routes[i].handler(method, query, m, body);
    }
    return Responses.error(404, "Service not found");
}
