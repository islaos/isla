// One keyboard section of HubKeys.
.pragma library

// Its name, items, items per row, what Enter on item `i` does, and optionally
// adjust(i, dir), true when item `i` took a Left (-1) or Right (1) itself, and
// step(i, key), the item an arrow goes to from `i` (-1 to leave) where the
// items are placed freely.
function group(name, count, cols, run, adjust, step) {
    return { name: name, count: count, cols: cols, run: run, adjust: adjust ?? null, step: step ?? null };
}
