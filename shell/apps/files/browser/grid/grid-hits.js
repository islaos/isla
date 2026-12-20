// Which grid entries a rubber band rectangle touches (content coordinates, tiles inset 8 px sideways and 4 px from the top).
.pragma library

// `band` is {x, y, w, h}; `grid` is {n, cw, ch, cols}: the entry count, the
// cell size and the column count. A tile counts when the band meets it
// inside the gaps around it.
function indexesIn(band, grid) {
    const {x, y, w, h} = band;
    const {n, cw, ch, cols} = grid;
    const hits = [];
    const r1 = Math.floor((y + h) / ch);
    const c1 = Math.min(cols - 1, Math.floor((x + w) / cw));
    for (let r = Math.max(0, Math.floor(y / ch)); r <= r1; r++) {
        for (let c = Math.max(0, Math.floor(x / cw)); c <= c1; c++) {
            const i = r * cols + c;
            const tx = c * cw + 8;
            const ty = r * ch + 4;
            if (i < n && x < tx + cw - 16 && x + w > tx && y < ty + ch - 4 && y + h > ty)
                hits.push(i);
        }
    }
    return hits;
}
