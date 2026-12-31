// The saved Home layout (hubLayout): read with care, keep what this session cannot show, and the first layout.
.pragma library

const VERSION = 2;
// Past this a saved row is nonsense; empty rows close anyway.
const MAX_ROW = 999;
const FIRST = [
    ["media", "Wide", 0, 0], // i18n: not text
    ["calendar", "Wide", 0, 1], // i18n: not text
    ["weather", "Wide", 2, 1], // i18n: not text
    ["notifications", "Wide", 0, 2], // i18n: not text
    ["apps", "Wide", 0, 3], // i18n: not text
    ["devicebattery", "Wide", 0, 4], // i18n: not text
];
// Widgets newer than a saved layout, by the version that added them: an older
// layout gets them once, at the end; a newer one without them was the user's choice.
const ADDED = [{ id: "devicebattery", size: "Wide", version: 2 }]; // i18n: not text

function cell(v, max) {
    const n = Math.floor(Number(v));
    return n > 0 ? Math.min(max, n) : 0;
}

// One saved widget, null when it has no id or size to keep.
function entry(w) {
    if (!w || typeof w.id !== "string" || typeof w.size !== "string") return null;
    return { id: w.id, size: w.size, x: cell(w.x, 3), y: cell(w.y, MAX_ROW) };
}

function introduce(list, version) {
    for (const a of ADDED)
        if (!(version >= a.version) && !list.some((w) => w.id === a.id))
            list.push({ id: a.id, size: a.size, x: 0, y: MAX_ROW });
}

// The saved widgets, or null when the value is no layout at all. Unknown ids and sizes stay.
function parse(raw) {
    // A list read by Quickshell's JsonAdapter fails Array.isArray: take any indexed object.
    const widgets = raw && typeof raw === "object" ? raw.widgets : null;
    if (!widgets || typeof widgets !== "object" || typeof widgets.length !== "number") return null;
    const list = Array.from(widgets)
        .map(entry)
        .filter((w) => w !== null);
    introduce(list, raw.version);
    return list.filter((w, i) => list.findIndex((o) => o.id === w.id) === i);
}

// The first layout, without the glances the old hub had hidden.
function first(hidden) {
    return FIRST.filter((w) => hidden.indexOf(w[0]) < 0).map((w) => ({ id: w[0], size: w[1], x: w[2], y: w[3] }));
}

// What this session can draw (`known` says so per item) and what it only keeps.
function split(list, known) {
    return { shown: list.filter(known), kept: list.filter((w) => !known(w)) };
}

// The value to save; a kept widget whose id is on screen again is dropped.
function pack(shown, kept) {
    // Kept first: a widget that comes back (media starting to play) takes its place again.
    const rest = kept.filter((k) => !shown.some((s) => s.id === k.id));
    return { version: VERSION, widgets: rest.concat(shown).map((w) => ({ id: w.id, size: w.size, x: w.x, y: w.y })) };
}
