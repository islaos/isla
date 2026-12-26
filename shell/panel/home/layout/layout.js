// Where the Home widgets sit on their 4 column grid: collisions move down, empty rows close, same sizes swap.
.pragma library

const COLS = 4;

// An item's footprint from `specs` ({id: {sizes, wide}}), null when the id or the size is unknown.
function dim(specs, item) {
    const spec = specs[item.id];
    if (!spec || spec.sizes.indexOf(item.size) < 0) return null;
    return footprint(spec, item.size);
}

function footprint(spec, size) {
    if (size === "S") return { w: 1, h: 1 };
    if (size === "Wide") return { w: spec.wide === 4 ? 4 : 2, h: 1 }; // i18n: not text
    return size === "Large" ? { w: 4, h: 2 } : null; // i18n: not text
}

function hit(specs, a, b) {
    const A = dim(specs, a),
        B = dim(specs, b);
    return a.x < b.x + B.w && b.x < a.x + A.w && a.y < b.y + B.h && b.y < a.y + A.h;
}

function copy(list) {
    return list.map((i) => Object.assign({}, i));
}

// Reading order: top to bottom, left to right.
function order(list) {
    return copy(list).sort((a, b) => a.y - b.y || a.x - b.x);
}

// What sat above an item in `list` stays above it once that one has moved.
function floor(specs, list, done, item, lead) {
    let y = item.y;
    for (const d of done) {
        const o = list.find((i) => i.id === d.id);
        const above = o.y + dim(specs, o).h <= item.y;
        if (d.id !== lead && above && o.x < item.x + dim(specs, item).w && item.x < o.x + dim(specs, o).w)
            y = Math.max(y, d.y + dim(specs, d).h);
    }
    return y;
}

function closeRows(specs, done) {
    const used = new Set();
    done.forEach((d) => {
        for (let k = 0; k < dim(specs, d).h; k++) used.add(d.y + k);
    });
    const rowsUsed = Array.from(used).sort((a, b) => a - b);
    done.forEach((d) => (d.y = rowsUsed.indexOf(d.y)));
}

// Widgets stay where they are put; only what collides moves down, and empty rows close. `lead` is placed first.
function compact(specs, list, lead) {
    const sorted = copy(list).sort((a, b) => (b.id === lead) - (a.id === lead) || a.y - b.y || a.x - b.x);
    const done = [];
    for (const item of sorted) {
        const t = Object.assign({}, item);
        t.x = Math.max(0, Math.min(COLS - dim(specs, t).w, t.x));
        if (item.id !== lead) t.y = floor(specs, list, done, item, lead);
        while (done.some((d) => hit(specs, t, d))) t.y++;
        done.push(t);
    }
    closeRows(specs, done);
    return list.map((i) => done.find((d) => d.id === i.id));
}

function rows(specs, list) {
    return list.reduce((n, i) => Math.max(n, i.y + dim(specs, i).h), 0);
}
