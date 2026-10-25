// Row rules for the browser list: which rows select, their heights and tops, and keyboard stepping.
.pragma library

const HEIGHTS = { header: 32, hero: 128, cards: 150, note: 84 };

function heightOf(row) {
    return HEIGHTS[row.kind] || 48;
}

// The y of every row, plus the total height as the last entry.
function topsOf(rows) {
    const tops = [];
    let y = 0;
    for (let i = 0; i < rows.length; i++) {
        tops.push(y);
        y += HEIGHTS[rows[i].kind] || 48;
    }
    tops.push(y);
    return tops;
}

function selectable(rows, i) {
    return i >= 0 && i < rows.length && HEIGHTS[rows[i].kind] === undefined;
}

// The first selectable row, or -1.
function first(rows) {
    for (let i = 0; i < rows.length; i++) {
        if (selectable(rows, i))
            return i;
    }
    return -1;
}

// The selectable row `delta` selectable rows away from `selected`, stopping
// at the last one found; with nothing selected, Down starts at the top and
// Up at the bottom. -1 when there is none.
function step(rows, selected, delta) {
    const dir = delta > 0 ? 1 : -1;
    let i = selected < 0 ? (dir > 0 ? -1 : rows.length) : selected;
    let left = Math.abs(delta);
    let last = selected;
    while (left > 0) {
        i += dir;
        if (i < 0 || i >= rows.length)
            break;
        if (selectable(rows, i)) {
            last = i;
            left--;
        }
    }
    return last;
}

// The scroll offset that keeps row i in a viewport of `height` (with its
// section header when one sits right above), 8 px from the edges.
function scrollFor(rows, tops, i, current, height) {
    const top = i > 0 && rows[i - 1].kind === "header" ? tops[i - 1] : tops[i];
    const bottom = tops[i] + heightOf(rows[i]);
    let v = current;
    if (top < v + 8)
        v = top - 8;
    else if (bottom > v + height - 8)
        v = bottom - height + 8;
    return Math.max(0, Math.min(v, tops[tops.length - 1] - height));
}
