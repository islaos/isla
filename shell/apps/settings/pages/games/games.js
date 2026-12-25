// The Games page's settings changes (each returns a new games.json object) and its words: limits, programs, what a running game gets.
.pragma library

// packages/isla-system/PROTOCOL.md, "Games". A limit is fps, 0 for none;
// an exception is unique by (exe, wine) and at most 64 are kept.
const presets = [30, 60, 90, 120, 144];
const maxExceptions = 64;

// The choices of a limit control: `none` names 0 ("Off" or "No limit").
function limitOptions(none) {
    return [[0, none]].concat(presets.map((p) => [p, String(p)])).concat([["custom", "Custom"]]);
}

function isPreset(limit) {
    return limit === 0 || presets.includes(limit);
}

function limitWord(limit) {
    return limit > 0 ? limit + " fps" : "No limit";
}

// A typed limit as fps, or -1 when it is not a whole number 1 to 1000.
function parseLimit(text) {
    const t = text.trim();
    if (!/^[0-9]{1,4}$/.test(t)) return -1;
    const n = parseInt(t, 10);
    return n >= 1 && n <= 1000 ? n : -1;
}

function withLimit(s, limit) {
    return Object.assign({}, s, { limit: limit });
}

function withMethod(s, method) {
    return Object.assign({}, s, { method: method });
}

function withOverlay(s, key, value) {
    return Object.assign({}, s, { overlay: Object.assign({}, s.overlay, { [key]: value }) });
}

function exceptionAt(s, exe, wine) {
    return s.exceptions.findIndex((e) => e.exe === exe && e.wine === wine);
}

function canAdd(s) {
    return s.exceptions.length < maxExceptions;
}

// A new exception starts at No limit under a global limit, else at 60:
// either way it differs from what the game had.
function withException(s, game, program) {
    if (exceptionAt(s, program.exe, program.wine) >= 0 || s.exceptions.length >= maxExceptions) return s;
    const added = {
        appid: game.appid ?? "",
        name: game.name,
        exe: program.exe,
        wine: program.wine,
        limit: s.limit > 0 ? 0 : 60,
    };
    return Object.assign({}, s, { exceptions: s.exceptions.concat([added]) });
}

function withExceptionLimit(s, index, limit) {
    const list = s.exceptions.map((e, i) => (i === index ? Object.assign({}, e, { limit: limit }) : e));
    return Object.assign({}, s, { exceptions: list });
}

function withoutException(s, index) {
    return Object.assign({}, s, { exceptions: s.exceptions.filter((e, i) => i !== index) });
}

// "Cities2.exe, through Proton" or "hl2_linux, native".
function programLine(exe, wine) {
    return wine ? exe + ".exe, through Proton" : exe + ", native";
}

// What a running game gets: its exception's limit, else the global one.
function effective(s, game) {
    const i = exceptionAt(s, game.exe, game.wine);
    return i >= 0 ? { index: i, limit: s.exceptions[i].limit } : { index: -1, limit: s.limit };
}

// "60 fps, from the frame rate limit. Overlay active"; plain "No limit"
// when neither sets one.
function runningLine(s, game) {
    const e = effective(s, game);
    const limit =
        e.index >= 0
            ? limitWord(e.limit) + ", from its exception"
            : e.limit > 0
              ? limitWord(e.limit) + ", from the frame rate limit"
              : "No limit";
    return limit + ". " + (game.mangohud ? "Overlay active" : "Restart the game to apply");
}

// Library games whose name holds every typed word, case folded.
function matching(games, query) {
    const words = query
        .toLowerCase()
        .split(/\s+/)
        .filter((w) => w !== "");
    return games.filter((g) => words.every((w) => g.name.toLowerCase().includes(w)));
}

function errorLine(code, message) {
    if (code === "invalid") return "Isla's system helper refused the change: " + message;
    if (code === "unknown") return "Isla's system helper is too old for Games. Update Isla, then open this page again.";
    if (String(code).endsWith("stopped")) return "Isla's system helper is not running, so the change was not saved.";
    return "The change could not be saved" + (message !== "" ? ": " + message : ".");
}

// The Add game picker's rows: each matched game (at most 8), with its programs under the opened one when it has several.
function pickRows(matches, opened) {
    const out = [];
    for (const game of matches.slice(0, 8)) {
        out.push({ game: game, program: null });
        if (game.appid === opened && game.exes.length > 1)
            for (const program of game.exes) out.push({ game: game, program: program });
    }
    return out;
}

// The hint under the Add game picker: why no game shows, or how many do.
function libraryLine(state, library, matches, query) {
    if (state !== "ready") return "";
    const empty = emptyLine(library, matches.length, query);
    if (empty !== "") return empty;
    if (matches.length > 8) return "Showing 8 of " + matches.length + " games. Type to narrow them down.";
    return library.truncated ? "Only the first 2000 games are listed." : "";
}

function emptyLine(library, shown, query) {
    if (library.steam === false) return "Steam isn't installed";
    if ((library.games ?? []).length === 0) return "No games installed in Steam yet";
    return shown === 0 ? "No game matches " + query.trim() : "";
}
