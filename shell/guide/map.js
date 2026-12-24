// The Features map's layout and keyboard walk: its columns of areas from the registry, each row's place, and where an arrow goes among the rows a search left lit.
.pragma library
.import "../services/guide/features.js" as Registry

// Rows 32 high, an area's label 24 (and 12 above every one but a column's
// first), columns 16 apart.
const ROW = 32;
const LABEL = 24;
const AREA_GAP = 12;
// The card: 1360 wide (four 316 columns, 24 in, 16 apart); 20 above the
// head (40), 16 to the columns, 16 to the foot (56) and 24 under it.
const WIDTH = 1360;
const FIXED = 20 + 40 + 16 + 16 + 56 + 24;

function cardWidth() {
    return WIDTH;
}

// The card's height with every column shown whole.
function fullHeight(view) {
    return FIXED + Math.max(...plan(view).map(c => c.height));
}

function fixedHeight() {
    return FIXED;
}

// [{ areas: [{ id, title, rows: [entry] }], height }] in the registry's
// column plan; read once by the card.
function plan(view) {
    const titles = {};
    Registry.areas().forEach(a => titles[a.id] = a.title);
    return Registry.columns().map(ids => {
        const areas = ids.map(id => ({
            id: id,
            title: titles[id],
            rows: Registry.all(view).filter(e => e.area === id)
        }));
        const height = areas.reduce((h, a, i) => h + (i > 0 ? AREA_GAP : 0) + LABEL + a.rows.length * ROW, 0);
        return { areas: areas, height: height };
    });
}

// Every row's column and top, by id.
function places(view) {
    const out = {};
    plan(view).forEach((col, c) => {
        let y = 0;
        col.areas.forEach((a, i) => {
            y += (i > 0 ? AREA_GAP : 0) + LABEL;
            a.rows.forEach(e => {
                out[e.id] = { c: c, y: y };
                y += ROW;
            });
        });
    });
    return out;
}

// The row an arrow leads to from `id`, among the `lit` ids: Up and Down
// (dy) the next lit row of the column, Left and Right (dx) the lit row of
// the next column with a lit row nearest in height. `id` itself where
// nothing is lit that way.
function walk(at, id, dx, dy, lit) {
    const here = at[id];
    const candidates = lit.filter(k => k !== id && at[k]);
    if (!here)
        return candidates.length > 0 ? candidates[0] : id;
    let best = id;
    let score = Infinity;
    for (const k of candidates) {
        const p = at[k];
        let s = Infinity;
        if (dy !== 0 && p.c === here.c && (p.y - here.y) * dy > 0)
            s = Math.abs(p.y - here.y);
        else if (dx !== 0 && (p.c - here.c) * dx > 0)
            s = Math.abs(p.c - here.c) * 100000 + Math.abs(p.y - here.y);
        if (s < score) {
            score = s;
            best = k;
        }
    }
    return best;
}
