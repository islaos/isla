// Result pane helpers: scrolling to a row or an offset, the row slot in view, and what is playing.
.pragma library
.import "../../selection.js" as Selection

function scrollTo(pane, scroll, v, snap) {
    scroll.target = Math.max(0, Math.min(v, pane.total - pane.height));
    if (snap) scroll.snap();
}

function ensureVisible(pane, scroll, i) {
    if (i >= 0 && i < pane.rows.length)
        scrollTo(pane, scroll, Selection.scrollFor(pane.rows, pane.tops, i, scroll.target, pane.height));
}

function edgeRow(pane, down) {
    const w = pane.window;
    if (!w || pane.rows.length === 0) return -1;
    return down ? w.rowAt(pane.offset() + 1) - 1 : w.rowAt(pane.offset() + pane.height - 1) + 1;
}

// The slot of the pool showing row i, or null when it is out of view.
function slotAt(pane, repeater, i) {
    const slot = repeater.itemAt(i % pane.poolSize);
    return slot && slot.index === i ? slot : null;
}

function flashRow(slot) {
    if (slot && slot.itemRow) slot.itemRow.flash();
}

function isPlaying(row, playingUri, contextUri) {
    return (
        row.uri !== undefined &&
        row.uri !== "" &&
        playingUri !== "" &&
        (row.uri === playingUri || row.uri === contextUri)
    );
}
