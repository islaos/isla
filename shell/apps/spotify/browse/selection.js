// Row selection rules for the browser list: section headers are never selected.
.pragma library

function selectable(rows, i) {
    return i >= 0 && i < rows.length && rows[i].kind !== "header";
}

// The first selectable row, or -1.
function first(rows) {
    for (let i = 0; i < rows.length; i++) {
        if (selectable(rows, i))
            return i;
    }
    return -1;
}

// The row `delta` away from `selected`, clamped to the list and stepping
// over headers, or -1 when there is none.
function step(rows, selected, delta) {
    let i = Math.max(0, Math.min(rows.length - 1, (selected < 0 ? -1 : selected) + delta));
    const dir = delta > 0 ? 1 : -1;
    while (i >= 0 && i < rows.length && !selectable(rows, i))
        i += dir;
    if (!selectable(rows, i)) {
        // Ran off the end into a header: search back the other way.
        i = Math.max(0, Math.min(rows.length - 1, i));
        while (i >= 0 && i < rows.length && !selectable(rows, i))
            i -= dir;
    }
    return selectable(rows, i) ? i : -1;
}
