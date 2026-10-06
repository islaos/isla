// In-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1.
.pragma library
.import "mock/responses.js" as Responses
.import "mock/player-state.js" as State
.import "mock/player-routes.js" as PlayerRoutes
.import "mock/catalog-routes.js" as CatalogRoutes

// An in-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1
// or by the dev harness. It answers the same paths with the same JSON shapes
// (post February 2026: playlist `items`, search limit capped at 10), so the
// service's normalizers and the views run exactly as they would live. Its
// catalog is the design mock's (mock/catalog.js), covers in mock/covers/.
//
// A reply is { status, body, headers?, hang? } (see mock/responses.js).
// setScenario(name) picks the account situation (mock/player-state.js lists
// the names and the store fields); setScenario('{"field": value}') merges
// store fields, which is what the dev IPC's `spotifydev set` does.

// Account and network failures, before any route: they hit every request.
function failure(method, path) {
    var s = State.store;
    if (!s.online)
        return Responses.offline();
    if (s.authReason === "expired")
        return Responses.expired();
    if (s.rateLimited)
        return Responses.rateLimited(s.retryAfter);
    if (method !== "GET")
        return null;
    if (!s.stateKnown && (path === "/me/player" || path === "/me/player/currently-playing"))
        return Responses.hang();
    if (s.hold.some(function (p) { return p === "*" || path.indexOf(p) === 0; }))
        return Responses.hang();
    var prefix = Object.keys(s.errors).filter(function (p) { return path.indexOf(p) === 0; })[0];
    return prefix ? Responses.error(s.errors[prefix], "Server error") : null;
}

function setScenario(name) {
    State.setScenario(name);
}

// The store as JSON-ready data, for the dev IPC.
function state() {
    return State.dump();
}

function handle(method, path, query, body) {
    query = query || {};
    var fail = failure(method, path);
    if (fail)
        return fail;
    if (path.indexOf("/me/player") === 0)
        return PlayerRoutes.handle(method, path, query, body);
    for (var i = 0; i < CatalogRoutes.routes.length; i++) {
        var m = path.match(CatalogRoutes.routes[i].pattern);
        if (m)
            return CatalogRoutes.routes[i].handler(method, query, m, body);
    }
    return Responses.error(404, "Service not found");
}
