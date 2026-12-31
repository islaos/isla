// Every Isla feature, once: its id, area, name, one line, glyph, keys, IPC calls, search words and the date it landed; the Features map, the Settings app's Features section and the launcher all read it.
.pragma library
.import "feature-list.js" as List

// The areas in reading order, and the map's four columns of them
// (balanced so the tallest column fits a 1080 p monitor at 100%).
const AREAS = [
    { id: "apps", title: QT_TRID_NOOP("guide.features.apps") },
    { id: "launcher", title: QT_TRID_NOOP("guide.features.launcher") },
    { id: "screen", title: QT_TRID_NOOP("guide.features.screen") },
    { id: "desktop", title: QT_TRID_NOOP("guide.features.desktop") },
    { id: "system", title: QT_TRID_NOOP("guide.features.system") },
    { id: "session", title: QT_TRID_NOOP("guide.features.session") },
    { id: "island", title: QT_TRID_NOOP("guide.features.island") },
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

// The apps a user can turn off, and the features that need another of them.
const APPS = ["slack", "whatsapp", "discord", "telegram", "spotify", "ytmusic", "files", "calendar", "mail"];
const NEEDS = { meeting: "calendar", "mail-notifications": "mail" };

function needs(entry) {
    return NEEDS[entry.id] ?? (APPS.includes(entry.id) ? entry.id : "");
}

// `entry` with the configured keys in place of its defaults.
function rebound(entry, keys) {
    if (!entry.keys.some((k) => k in keys)) return entry;
    return Object.assign({}, entry, { keys: entry.keys.reduce((out, k) => out.concat(k in keys ? keys[k] : [k]), []) });
}

// The registry as `view` ({off: [app], keys: {default: [keys]}}) has it,
// the whole of it with the default keys without one (IslaState.featureView;
// the site reads the defaults).
function all(view) {
    if (!view) return FEATURES;
    return FEATURES.filter((e) => !view.off.includes(needs(e))).map((e) => rebound(e, view.keys));
}

function areas() {
    return AREAS.map((a) => ({ id: a.id, title: qsTrId(a.title) }));
}

// A feature's name, line, words or hint in the chosen language; the
// registry keeps the key.
function text(source) {
    return source ? qsTrId(source) : "";
}

function columns() {
    return COLUMNS;
}

function byId(id, view) {
    return all(view).find((e) => e.id === id) ?? null;
}

// The newest `added` day, "YYYY-MM-DD".
function newest(view) {
    return all(view).reduce((top, e) => (e.added > top ? e.added : top), "");
}

const MODS = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift" }; // i18n: not text
const NAMES = {
    grave: "`",
    comma: ",",
    "code:61": "/",
    "code:97": "/",
    bracketleft: "[",
    bracketright: "]",
    equal: "=",
    minus: "-",
    BackSpace: "Backspace", // i18n: not text
    Super_L: "",
    down: "Down", // i18n: not text
    up: "Up", // i18n: not text
    home: "Home", // i18n: not text
};

// A bind's keys as keycap words: "SUPER SHIFT, D" is ["Super", "Shift",
// "D"]; a tap of Super alone is ["Super"].
function caps(bind) {
    const [mods, key] = bind.split(",").map((s) => s.trim());
    const out = mods
        .split(" ")
        .filter((m) => m !== "")
        .map((m) => MODS[m] ?? m);
    const name = key in NAMES ? NAMES[key] : key.length === 1 ? key.toUpperCase() : key;
    return name === "" ? out : out.concat([name]);
}

// The first bind's keycaps; a typed prefix ("=") as one cap; [] when it
// has neither, or shows words instead (`hint`).
function keycaps(entry) {
    if (entry.keys.length === 0) return entry.hint && entry.hint.length === 1 ? [entry.hint] : [];
    return entry.hint ? [] : caps(entry.keys[0]);
}

// "Super+Shift+D", for a line or a tooltip; "" without a bind.
function keyText(entry) {
    return entry.keys.length > 0 && !entry.hint ? caps(entry.keys[0]).join("+") : "";
}

// Lower case without accents, so "musica" finds "Música".
function fold(value) {
    return value
        .normalize("NFD") // i18n: not text
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase();
}

// The searched strings folded once each, in every language they were asked in.
const FOLDED = new Map();

function folded(source) {
    if (!FOLDED.has(source)) FOLDED.set(source, fold(source));
    return FOLDED.get(source);
}

// Whether `entry` holds every word of `query` in its name, line or words,
// in English or in the chosen language, accents aside.
function matches(entry, query) {
    const terms = fold(String(query ?? ""))
        .split(/\s+/)
        .filter((t) => t !== "");
    const keys = [entry.name, entry.line, entry.words];
    // "en:" is a text's English in every language (packages/isla-native/i18n).
    const hay = keys
        .map((key) => qsTrId("en:" + key))
        .concat(keys.map(text))
        .map(folded)
        .join(" ");
    return terms.every((t) => hay.includes(t));
}
