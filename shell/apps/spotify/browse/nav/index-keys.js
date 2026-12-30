// The fast-scroll bubble's key for every row of a long list: its letter (A to Z), its month added, or its position.
.pragma library
.import "paging.js" as Paging
.import "../../service/rows/dates.js" as Dates
.import "../../../../services/i18n/locale.js" as Lang

// Memos shared by every list: formatted positions and months.
let positions = [];
let grouping = "";
const months = {};

// "1,240" in the interface's locale (tabular digits are the bubble's).
function positionOf(n) {
    const locale = Lang.chosen();
    if (grouping !== locale.name) positions = [];
    grouping = locale.name;
    while (positions.length < n) positions.push(Number(positions.length + 1).toLocaleString(locale, "f", 0));
    return positions[n - 1];
}

// "Mar 2024" from an ISO time, in the local time zone and the system
// locale (a song liked on 1 April 01:00 at UTC+3 reads "Apr"); "" without one.
function monthOf(iso) {
    if (!iso) return "";
    const d = new Date(iso);
    if (isNaN(d.getTime())) return "";
    const ym = Dates.code() + (d.getFullYear() * 12 + d.getMonth());
    if (months[ym] === undefined) months[ym] = Dates.format(new Date(d.getFullYear(), d.getMonth(), 1), Dates.MONTH);
    return months[ym];
}

// The index mode of a page: "name" once sorted A to Z, "added" for a list
// in date-added order, "order" for a list in its own order; "" for lists
// that are neither paged nor whole (search, Home, Recent, the Queue).
function modeOf(p) {
    if (!p || (!p.paged && !p.natural)) return "";
    return p.natural ? "name" : p.sort === "added" ? "added" : "order"; // i18n: not text
}

// One key per row; the head rows take the first item's key. Rows not
// loaded yet, and dates Spotify left out, fall back to the position.
function keysOf(p) {
    const mode = modeOf(p);
    if (mode === "") return [];
    const rows = p.rows;
    const keys = new Array(rows.length);
    positionOf(rows.length - p.prefix);
    for (let i = p.prefix; i < rows.length; i++) {
        const r = rows[i];
        let key = "";
        if (mode === "name") key = Paging.letterOf(r.title);
        else if (mode === "added" && r !== Paging.BONE) key = monthOf(r.addedAt);
        keys[i] = key !== "" ? key : positions[i - p.prefix];
    }
    for (let i = 0; i < p.prefix && i < rows.length; i++) keys[i] = rows.length > p.prefix ? keys[p.prefix] : "";
    return keys;
}
