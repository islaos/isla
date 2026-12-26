// The changes a user makes to the Home grid: move, add, remove, resize, and the keyboard's neighbour.
.pragma library
.import "layout.js" as Layout

// `id` at a cell; the one same-size widget under it swaps places.
function place(specs, list, id, x, y) {
    const next = Layout.copy(list),
        me = next.find((i) => i.id === id),
        d = Layout.dim(specs, me);
    const from = { x: me.x, y: me.y };
    me.x = Math.max(0, Math.min(Layout.COLS - d.w, x));
    me.y = Math.max(0, y);
    const under = next.filter((o) => o !== me && Layout.hit(specs, o, me));
    if (under.length === 1 && Layout.dim(specs, under[0]).w === d.w && Layout.dim(specs, under[0]).h === d.h) {
        const o = under[0],
            ox = o.x,
            oy = o.y;
        o.x = from.x;
        o.y = from.y;
        me.x = ox;
        me.y = oy;
    }
    return Layout.compact(specs, next, id);
}

// The keyboard's move: the first distance in (dx, dy) that changes anything, null when none does.
function move(specs, list, id, dx, dy) {
    const item = list.find((i) => i.id === id);
    for (let n = 1; n <= 8; n++) {
        const next = place(specs, list, id, item.x + dx * n, item.y + dy * n);
        const me = next.find((i) => i.id === id);
        if (me.x !== item.x || me.y !== item.y) return next;
    }
    return null;
}

// A new widget takes the first free spot.
function add(specs, list, id, size) {
    const item = { id: id, size: size, x: 0, y: 0 };
    const w = Layout.dim(specs, item).w;
    for (; ; item.y++) {
        for (item.x = 0; item.x <= Layout.COLS - w; item.x++) {
            if (!list.some((o) => Layout.hit(specs, item, o))) return Layout.compact(specs, list.concat(item), id);
        }
    }
}

function remove(specs, list, id) {
    return Layout.compact(
        specs,
        list.filter((i) => i.id !== id)
    );
}

function resize(specs, list, id, size) {
    const next = Layout.copy(list),
        me = next.find((i) => i.id === id);
    me.size = size;
    me.x = Math.min(me.x, Layout.COLS - Layout.dim(specs, me).w);
    return Layout.compact(specs, next, id);
}

// The size whose footprint is closest to `w` by `h` cells (the resize grip).
function nearest(spec, w, h) {
    const score = (size) => {
        const d = Layout.footprint(spec, size);
        return Math.hypot((d.w - w) * 1.3, d.h - h);
    };
    return spec.sizes.slice().sort((a, b) => score(a) - score(b))[0];
}

function cycle(spec, size) {
    return spec.sizes[(spec.sizes.indexOf(size) + 1) % spec.sizes.length];
}

// The widget next to `id` towards (dx, dy), "" when there is none.
function neighbor(specs, list, id, dx, dy) {
    const center = (i) => ({ x: i.x + Layout.dim(specs, i).w / 2, y: i.y + Layout.dim(specs, i).h / 2 });
    const from = center(list.find((i) => i.id === id));
    let best = "",
        score = Infinity;
    for (const item of list) {
        const p = center(item),
            along = (p.x - from.x) * dx + (p.y - from.y) * dy;
        const total = along + 2 * (Math.abs((p.x - from.x) * dy) + Math.abs((p.y - from.y) * dx));
        if (item.id !== id && along > 0.1 && total < score) {
            best = item.id;
            score = total;
        }
    }
    return best;
}
