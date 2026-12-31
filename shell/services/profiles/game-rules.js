// Which device profile the running games ask for: the exception's choice or the default, the last started wins.
.pragma library

function key(game) {
    return game.exe + "|" + (game.wine ? "wine" : "native"); // i18n: not text
}

// The running games' keys in the order they started: those still running keep their place.
function order(before, running) {
    const now = running.map(key);
    const kept = before.filter((k) => now.includes(k));
    return kept.concat(now.filter((k, i) => !kept.includes(k) && now.indexOf(k) === i));
}

// null (same as every game), "" (none) or an existing profile's id.
function choice(games, k, ids) {
    const id = games[k];
    return id === "" || ids.includes(id) ? id : null;
}

// The profile for a running game: its exception's choice, else the default.
function profileFor(state, k, exceptions, ids) {
    const own = exceptions.some((e) => key(e) === k) ? choice(state.games, k, ids) : null;
    return own !== null ? own : ids.includes(state.fallback) ? state.fallback : "";
}

// Some rule names a profile, so games have to be watched.
function named(state, exceptions, ids) {
    return ids.includes(state.fallback) || exceptions.some((e) => ids.includes(state.games[key(e)]));
}
