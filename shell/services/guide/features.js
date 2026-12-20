// Every Isla feature, once: its id, area, name, one line, glyph, keys, IPC calls, search words and the date it landed; the Features map, the Settings app's Features section and the launcher all read it.
.pragma library
.import "feature-list.js" as List

// The areas in reading order, and the map's four columns of them
// (balanced so the tallest column fits a 1080 p monitor at 100%).
const AREAS = [
    { id: "apps", title: "Apps" },
    { id: "launcher", title: "Launcher" },
    { id: "screen", title: "Screen" },
    { id: "desktop", title: "Desktop" },
    { id: "system", title: "System" },
    { id: "session", title: "Session" },
    { id: "island", title: "Island" }
];
const COLUMNS = [["apps", "launcher", "session"], ["screen", "desktop"], ["system"], ["island"]];

// One entry. `keys` are written as Hyprland binds them ("SUPER SHIFT, D"),
// the first one shown; `ipc` the calls it answers to ("target function");
// `glyph` a Theme.glyph key; `added` the day it merged. Extras: `tile`,
// the Control center tile whose switch stands for it in the launcher;
// `launcher: false`, a feature the launcher lists as its own result (an
// app of IslaAppList, the recorder's live results, the launcher itself);
// `tool`, a screen tool that waits for the view it came from to leave the
// screen; `opens: false` with `hint`, a feature no list can open; `hint`
// alone, words shown instead of the keys.
function f(id, area, name, line, glyph, keys, ipc, words, added, extra) {
    return Object.assign({ id, area, name, line, glyph, keys, ipc, words, added }, extra ?? {});
}

const FEATURES = List.build(f);

// The registry, the areas and the map's columns (a library's top-level
// const is not visible from QML).
function all() {
    return FEATURES;
}

function areas() {
    return AREAS;
}

function columns() {
    return COLUMNS;
}

function byId(id) {
    return FEATURES.find(e => e.id === id) ?? null;
}

// The newest `added` day, "YYYY-MM-DD".
function newest() {
    return FEATURES.reduce((top, e) => e.added > top ? e.added : top, "");
}

const MODS = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift" };
const NAMES = { grave: "`", comma: ",", "code:61": "/", "code:97": "/", bracketleft: "[", bracketright: "]", equal: "=", minus: "-", BackSpace: "Backspace", Super_L: "", down: "Down", up: "Up", home: "Home" };

// A bind's keys as keycap words: "SUPER SHIFT, D" is ["Super", "Shift",
// "D"]; a tap of Super alone is ["Super"].
function caps(bind) {
    const [mods, key] = bind.split(",").map(s => s.trim());
    const out = mods.split(" ").filter(m => m !== "").map(m => MODS[m] ?? m);
    const name = key in NAMES ? NAMES[key] : key.length === 1 ? key.toUpperCase() : key;
    return name === "" ? out : out.concat([name]);
}

// The first bind's keycaps; a typed prefix ("=") as one cap; [] when it
// has neither, or shows words instead (`hint`).
function keycaps(entry) {
    if (entry.keys.length === 0)
        return entry.hint && entry.hint.length === 1 ? [entry.hint] : [];
    return entry.hint ? [] : caps(entry.keys[0]);
}

// "Super+Shift+D", for a line or a tooltip; "" without a bind.
function keyText(entry) {
    return entry.keys.length > 0 && !entry.hint ? caps(entry.keys[0]).join("+") : "";
}

// Whether `entry` holds every word of `query` in its name, line or words.
function matches(entry, query) {
    const terms = String(query ?? "").toLowerCase().split(/\s+/).filter(t => t !== "");
    const hay = (entry.name + " " + entry.line + " " + entry.words).toLowerCase();
    return terms.every(t => hay.includes(t));
}
