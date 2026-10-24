// The launcher's modes: the first character typed picks one (= calculator, : emoji, > clipboard), the rest is its query.
.pragma library

// In the order of the field's chips.
const CHIPS = [
    { prefix: "=", mode: "calc", label: "Calculator" },
    { prefix: ":", mode: "emoji", label: "Emoji" },
    { prefix: ">", mode: "clip", label: "Clipboard" }
];

// The chips, for the field (a library's top-level const is not visible
// from QML).
function chips() {
    return CHIPS;
}

// { mode: "apps" | "calc" | "emoji" | "clip", query }.
function parse(text) {
    const t = text.replace(/^\s+/, "");
    const chip = CHIPS.find(c => t.startsWith(c.prefix));
    return chip ? { mode: chip.mode, query: t.slice(1).trim() } : { mode: "apps", query: t.trim() };
}

// The field's text after a chip's click: its prefix in front of the query,
// or the bare query when that mode is already on.
function toggled(text, prefix) {
    const p = parse(text);
    const chip = CHIPS.find(c => c.prefix === prefix);
    return p.mode === chip.mode ? p.query : prefix + p.query;
}
