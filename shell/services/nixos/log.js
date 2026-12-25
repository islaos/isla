// The NixOS switch log's cleaning: its last lines without terminal codes or control characters, store paths by name, and the failed units and first error it names.
.pragma library

const MAX_LINES = 500;

// The last MAX_LINES lines of `text`, cleaned: {text, cut} (`cut`: older
// lines were dropped). Only the tail is cleaned, so the work stays the
// same however long the log grows.
function tail(text) {
    let end = text.length;
    if (end > 0 && text[end - 1] === "\n") end--;
    let at = end,
        lines = 0;
    while (lines < MAX_LINES) {
        at = text.lastIndexOf("\n", at - 1);
        if (at < 0) break;
        lines++;
    }
    return {
        text: clean(text.slice(at >= 0 ? at + 1 : 0, end)),
        cut: at >= 0,
    };
}

// Escape sequences go (CSI, OSC, the rest), a carriage return keeps only
// what was drawn after it (a progress line redrawn in place), tabs become
// spaces, and every other control, bidi or format character goes, so a
// program's output can never reorder or hide what the card shows. Store
// paths show by name, as the card's errors do.
function clean(s) {
    return s
        .replace(/\x1b\[[0-?]*[ -\/]*[@-~]/g, "")
        .replace(/\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)?/g, "")
        .replace(/\x1b[@-_]?/g, "")
        .replace(/[^\n]*\r(?!\n)/g, "")
        .replace(/\r/g, "")
        .replace(/\t/g, "    ")
        .replace(
            /[\x00-\x09\x0b-\x1f\x7f-\x9f\u00ad\u061c\u180e\u200b-\u200f\u2028-\u202e\u2060-\u206f\ufeff\ufff9-\ufffb]/g,
            ""
        )
        .replace(/\/nix\/store\/[0-9a-df-np-sv-z]{32}-/g, "/nix/store/\u2026-");
}

// switch-to-configuration's "the following units failed: a.service,
// b.service" (its last such line), at most 6 names, each a plain unit
// name.
function failedUnits(text) {
    const lines = text.match(/the following units failed: [^\n]*/g);
    if (!lines) return [];
    const names = lines[lines.length - 1].replace(/^the following units failed: /, "").split(/,\s*/);
    return names.filter((n) => /^[\w@.:\\-]{1,100}$/.test(n)).slice(0, 6);
}

// The first error in the log for a failure nix said nothing about (the
// switch script's own, polkit's): the first line that starts with
// "error" and the one after it, else the last line; at most 300
// characters.
function firstError(text) {
    const lines = text
        .split("\n")
        .map((l) => l.trim())
        .filter((l) => l !== "");
    const at = lines.findIndex((l) => /^error\b/i.test(l));
    const picked = at >= 0 ? lines.slice(at, at + 2) : lines.slice(-1);
    return picked.join("\n").slice(0, 300);
}
