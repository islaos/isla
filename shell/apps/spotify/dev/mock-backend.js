// In-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1.
.pragma library
.import "mock/responses.js" as Responses
.import "mock/state/player-state.js" as State
.import "mock/routes/player-routes.js" as PlayerRoutes
.import "mock/routes/catalog-routes.js" as CatalogRoutes

// An in-memory stand-in for api.spotify.com, used when ISLA_SPOTIFY_MOCK=1
// or by the dev harness. It answers the same paths with the same JSON shapes
// (post February 2026: playlist `items`, search limit capped at 10), so the
// service's normalizers and the views run exactly as they would live. Its
// catalog is the design mock's (mock/catalog.js), covers in mock/covers/.
//
// setScenario(name) picks the account situation (mock/state/player-state.js lists
// the names and the store fields); setScenario('{"field": value}') merges
// store fields, which is what the dev IPC's `spotifydev set` does.
// setLibrary("large") swaps in the generated library of mock/large.js.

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
    if (!prefix)
        return null;
    // A 429 on one path carries the Retry-After the client backs off by.
    return s.errors[prefix] === 429 ? Responses.rateLimited(s.retryAfter) : Responses.error(s.errors[prefix], "Server error");
}

function setScenario(name) {
    State.setScenario(name);
}

// The library every fresh store starts with: "large" (ISLA_SPOTIFY_MOCK_LIBRARY=large) or the catalog's.
function setLibrary(mode) {
    State.setLibrary(mode);
}

// The store as JSON-ready data, for the dev IPC.
function state() {
    return State.dump();
}

function handle(method, path, query, body) {
    query = query || {};
    // Library requests per path (the player's polls left out), for counting
    // what a step costs: `spotifydev state` shows them, a set of
    // {"calls":{}} clears them.
    if (path.indexOf("/me/player") !== 0)
        State.store.calls[path] = (State.store.calls[path] || 0) + 1;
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
