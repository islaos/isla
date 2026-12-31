// Sparse list rules: placeholder rows for pages not loaded yet, which pages a range needs, and the A to Z order.
.pragma library
.import "../../service/rows/words.js" as Words

const PAGE = 50;
// One shared placeholder: 48 tall like a row, selectable, plays nothing.
const BONE = Object.freeze({ kind: "bone", key: "bone", title: "", uri: "" });

// The first page's rows followed by a placeholder for every item not loaded.
function withBones(rows, prefix, total) {
    const missing = Math.max(0, total - (rows.length - prefix));
    return missing > 0 ? rows.concat(new Array(missing).fill(BONE)) : rows;
}

// The item offsets (multiples of PAGE) of the pages holding rows from..to
// that hold placeholders and are neither fetched nor in flight.
function missingOffsets(p, from, to) {
    const out = [];
    const start = Math.max(0, from - p.prefix);
    const end = Math.min(p.total - 1, to - p.prefix);
    for (let off = Math.floor(start / PAGE) * PAGE; off <= end; off += PAGE) {
        if (!p.fetched[off] && !p.pending[off] && p.rows[p.prefix + off] === BONE) out.push(off);
    }
    return out;
}

// A copy of `rows` with a fetched page put in place of its placeholders.
// A page shorter than PAGE (items Spotify left out) keeps its remaining
// placeholders, so every later row stays where it was.
function placePage(rows, prefix, offset, pageRows) {
    const next = rows.slice();
    const at = prefix + offset;
    const n = Math.min(pageRows.length, next.length - at);
    for (let i = 0; i < n; i++) next[at + i] = pageRows[i];
    return next;
}

// The first offset at or after `from` not fetched or in flight, or -1.
function nextOffset(p, from) {
    for (let off = from; off < p.total; off += PAGE) {
        if (!p.fetched[off] && !p.pending[off]) return off;
    }
    return -1;
}

// Items fetched so far, for the sorting progress.
function fetchedCount(p) {
    return Math.min(p.total, Object.keys(p.fetched).length * PAGE);
}

// Latin letters NFD does not split into a base letter and a mark.
const LETTERS = {
    "\u00f8": "o",
    "\u00e6": "ae",
    "\u0153": "oe",
    "\u00df": "ss",
    "\u0111": "d",
    "\u0142": "l",
    "\u00fe": "th",
    "\u00f0": "d",
    "\u0131": "i",
};

// Accent and case folded, the way an index letter reads a title.
function fold(text) {
    return String(text || "")
        .normalize("NFD") // i18n: not text
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase()
        .replace(/[\u00f8\u00e6\u0153\u00df\u0111\u0142\u00fe\u00f0\u0131]/g, (c) => LETTERS[c]);
}

// The index letter of a title: its first letter folded to A to Z, or "#"
// for digits, symbols and other scripts.
function letterOf(text) {
    const c = fold(String(text || "").trim()).charAt(0);
    return c >= "a" && c <= "z" ? c.toUpperCase() : "#";
}

// The head rows, then the items by name: "#" first, then A to Z, each by
// folded title. Placeholders left by short pages drop out.
function byName(rows, prefix) {
    const items = rows
        .slice(prefix)
        .filter((r) => r !== BONE)
        .map((r) => {
            const f = fold(String(r.title || "").trim());
            return { row: r, group: f.charAt(0) >= "a" && f.charAt(0) <= "z" ? 1 : 0, f: f };
        });
    items.sort((a, b) => a.group - b.group || (a.f < b.f ? -1 : a.f > b.f ? 1 : 0));
    return rows.slice(0, prefix).concat(items.map((x) => x.row));
}

// A list's own order after an Isla write: `write` ({ uris, removed }) took
// songs out, or the newest page (`first`, Spotify's offset 0) brings ones
// not there yet to the top. Null when the newest page did not load.
function merged(natural, prefix, first, write) {
    const gone = write && write.removed ? write.uris : [];
    const items = natural.slice(prefix).filter((r) => r !== BONE && gone.indexOf(r.uri) < 0);
    const known = {};
    for (const r of items) known[r.uri] = true;
    const fresh = (first || []).filter((r) => !known[r.uri] && gone.indexOf(r.uri) < 0);
    return natural.slice(0, prefix).concat(fresh, items);
}

// The head rows with the count they show ("5,000 songs", "126 playlists")
// set to `total`.
function newCount(row, total) {
    const field = row.kind === "header" ? "side" : "facts";
    const said = row.say ? row.say[field] : undefined;
    if (said === undefined) return row;
    const first = said.parts ? said.parts[0] : said;
    if (first.unit === undefined) return row;
    const count = Words.count(first.unit, total);
    const value = said.parts ? Words.join(said.sep, [count].concat(said.parts.slice(1))) : count;
    return Words.set(Object.assign({}, row), field, value);
}

function recounted(rows, prefix, total) {
    const head = rows.slice(0, prefix).map((r) => newCount(r, total));
    return head.concat(rows.slice(prefix));
}

// The items among `rows` after the head rows, placeholders left out.
function itemCount(rows, prefix) {
    let n = 0;
    for (let i = prefix; i < rows.length; i++) {
        if (rows[i] !== BONE) n++;
    }
    return n;
}
