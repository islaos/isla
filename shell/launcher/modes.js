// The launcher's modes: the first character typed picks one (= calculator, : emoji, > clipboard), the rest is its query.
.pragma library

// In the order of the field's chips.
const CHIPS = [
    { prefix: "=", mode: "calc", glyphName: "calculator", label: QT_TRID_NOOP("launcher.modes.calculator") },
    { prefix: ":", mode: "emoji", glyphName: "emoticon", label: QT_TRID_NOOP("launcher.modes.emoji") },
    { prefix: ">", mode: "clip", glyphName: "clipboard", label: QT_TRID_NOOP("launcher.modes.clipboard") },
];

// A chip's label in the chosen language.
function text(label) {
    return qsTrId(label);
}

// The chips, for the field (a library's top-level const is not visible
// from QML).
function chips() {
    return CHIPS;
}

// { mode: "apps" | "calc" | "emoji" | "clip", query }. A `pinned` mode (the
// launcher opened in it, Super+V) takes the whole text as its query.
function parse(text, pinned) {
    if (pinned) return { mode: pinned, query: text.trim() };
    const t = text.replace(/^\s+/, "");
    const chip = CHIPS.find((c) => t.startsWith(c.prefix));
    return chip ? { mode: chip.mode, query: t.slice(1).trim() } : { mode: "apps", query: t.trim() }; // i18n: not text
}

// The text that means the same once the pinned mode lets go: its prefix in
// front.
function unpinned(text, pinned) {
    const chip = CHIPS.find((c) => c.mode === pinned);
    return chip ? chip.prefix + text : text;
}

// The field's text after a chip's click: its prefix in front of the query,
// or the bare query when that mode is already on.
function toggled(text, prefix) {
    const p = parse(text);
    const chip = CHIPS.find((c) => c.prefix === prefix);
    return p.mode === chip.mode ? p.query : prefix + p.query;
}
