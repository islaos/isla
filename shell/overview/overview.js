// The workspace overview's pure parts: the workspaces per monitor, the grid's cell size and places, the arrow keys' walk, and where a window sits in its cell.
.pragma library

// Cells per row, the gaps (HANDOFF spacing scale), and the widest cell.
var columns = 4;
var gap = 12;
var sectionGap = 16;
var labelHeight = 28;
var maxCell = 224;
var minCell = 120;

// A monitor's regular workspaces, by number.
function workspacesOf(all, monitor) {
    return all
        .filter(function (w) {
            return w.id > 0 && w.monitor === monitor;
        })
        .sort(function (a, b) {
            return a.id - b.id;
        });
}

function rowsOf(count) {
    return Math.max(1, Math.ceil(count / columns));
}

function colsOf(count) {
    return Math.max(1, Math.min(columns, count));
}

// The ShellScreen named `name` among `screens`, or null.
function screenOf(screens, name) {
    for (var i = 0; i < screens.length; i++) {
        if (screens[i].name === name) return screens[i];
    }
    return null;
}

// A screen's height over its width (16:9 when unknown).
function aspectOf(screen) {
    return screen && screen.width > 0 ? screen.height / screen.width : 0.5625;
}

// The widest cell (at most maxCell, at least minCell) whose sections fit
// in `room` px of height. `sections`: [{count, aspect}], aspect being the
// monitor's height over its width; `fixed`: the card's head, paddings and
// section labels. A cell's height is its box plus its label.
function cellWidth(sections, room, fixed) {
    var perWidth = 0;
    var rest = fixed;
    for (var i = 0; i < sections.length; i++) {
        var rows = rowsOf(sections[i].count);
        perWidth += rows * sections[i].aspect;
        rest += rows * labelHeight + (rows - 1) * gap + (i > 0 ? sectionGap : 0);
    }
    if (perWidth <= 0) return maxCell;
    return Math.max(minCell, Math.min(maxCell, Math.floor((room - rest) / perWidth)));
}

// The card's height as its column lays it out, known before any cell is
// built: paddings (20 each side), the head (40) and its gap (16), then
// per section its label when `labelled`, its rows of cells (a box of
// `cell` times the aspect, rounded, and its label) with their gaps, and
// the gaps between sections. A monitor with no workspace has no rows.
function cardHeight(sections, cell, labelled) {
    var height = 40 + 40 + 16;
    for (var i = 0; i < sections.length; i++) {
        var rows = sections[i].count > 0 ? rowsOf(sections[i].count) : 0;
        height +=
            (labelled ? labelHeight : 0) +
            rows * (Math.round(cell * sections[i].aspect) + labelHeight) +
            Math.max(0, rows - 1) * gap +
            (i > 0 ? sectionGap : 0);
    }
    return height;
}

// Every workspace's place, in the card's order: [{workspace, row, col}],
// rows counted across the monitor sections from the top.
function places(sections) {
    var out = [];
    var row = 0;
    for (var i = 0; i < sections.length; i++) {
        var list = sections[i];
        for (var k = 0; k < list.length; k++)
            out.push({
                workspace: list[k],
                row: row + Math.floor(k / columns),
                col: k % columns,
            });
        row += rowsOf(list.length);
    }
    return out;
}

// The place an arrow leads to from place `at`: left and right (dx) walk
// the card's order, wrapping; up and down (dy) go to the nearest column
// of the row above or below, staying put at the edges.
function walk(list, at, dx, dy) {
    var n = list.length;
    if (n === 0) return -1;
    if (at < 0) return 0;
    if (dx !== 0) return (at + dx + n) % n;
    var row = list[at].row + dy;
    var best = at;
    var dist = Infinity;
    for (var i = 0; i < n; i++) {
        if (list[i].row !== row) continue;
        var d = Math.abs(list[i].col - list[at].col);
        if (d < dist) {
            dist = d;
            best = i;
        }
    }
    return best;
}

// The screen (of `screens`, {x, y, width, height}) holding point x, y,
// else `own`.
function holder(screens, own, x, y) {
    for (var i = 0; i < screens.length; i++) {
        var s = screens[i];
        if (x >= s.x && x < s.x + s.width && y >= s.y && y < s.y + s.height) return s;
    }
    return own;
}

// A window's rect in a box of `boxW` x `boxH` miniaturizing screen
// `own`, from its Hyprland geometry (`at`, `size`); null while Hyprland
// has not reported it. A workspace moved to another monitor while hidden
// keeps the old monitor's places until it is shown, so a window is
// placed by its share of whichever screen holds it.
function rectOf(ipc, own, screens, boxW, boxH) {
    if (!ipc || !ipc.at || !ipc.size || !own || own.width <= 0 || own.height <= 0) return null;
    var s = holder(screens, own, ipc.at[0], ipc.at[1]);
    var kx = boxW / s.width;
    var ky = boxH / s.height;
    return {
        x: Math.round((ipc.at[0] - s.x) * kx),
        y: Math.round((ipc.at[1] - s.y) * ky),
        width: Math.max(8, Math.round(ipc.size[0] * kx)),
        height: Math.max(8, Math.round(ipc.size[1] * ky)),
    };
}

// The clock in milliseconds: performance.now() (sub-millisecond) when the engine has it, else Date.now().
function now() {
    return typeof performance !== "undefined" ? performance.now() : Date.now();
}
