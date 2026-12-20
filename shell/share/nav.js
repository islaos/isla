// The share picker's selection: the thumbnail scale, the arrows over screens, windows and the region, and the answer for a selection.
.pragma library

// One thumbnail scale for every monitor, 0.11875 unless they would not fit the 712 px row.
function factor(widths) {
    const total = widths.reduce((a, w) => a + w, 0);
    const room = 712 - 20 * Math.max(0, widths.length - 1);
    return total > 0 ? Math.min(0.11875, room / total) : 0.11875;
}

// Rows of flat indexes, for the arrows.
function rows(screens, windowRows, region) {
    const result = [[...Array(screens).keys()]];
    for (let r = 0; r < windowRows; r++)
        result.push([screens + 2 * r, screens + 2 * r + 1].filter(i => i < region));
    result.push([region]);
    return result;
}

// The selection after an arrow: up or down by row, left or right by one.
function move(screens, windowRows, region, selected, dx, dy) {
    const all = rows(screens, windowRows, region);
    let r = all.findIndex(row => row.includes(selected));
    let c = all[r].indexOf(selected);
    if (dy === 0)
        return Math.max(0, Math.min(region, selected + dx));
    r = Math.max(0, Math.min(all.length - 1, r + dy));
    c = Math.min(c, all[r].length - 1);
    return all[r][c];
}

// [the portal's answer, its name on the island] for the selection.
function answer(screens, windows, region, selected) {
    if (selected < screens.length)
        return ["screen:" + screens[selected].name, screens[selected].name];
    if (selected < region) {
        const w = windows[selected - screens.length];
        return ["window:" + w.handle, w.app || w.title];
    }
    return ["region", "Region"];
}
