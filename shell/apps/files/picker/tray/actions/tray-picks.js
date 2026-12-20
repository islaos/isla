// Picker tray picks: toggling a file, a click on a tile, and answering with the picks.
.import "../tray-logic.js" as Logic

function toggle(ctrl, entry) {
    if (!entry || entry.dir)
        return;
    if (Logic.orderOf(ctrl.selected, entry.path) > 0)
        ctrl.selected = ctrl.selected.filter(e => e.path !== entry.path);
    else
        ctrl.selected = ctrl.multiple ? ctrl.selected.concat([entry]) : [entry];
}

// A click on the tile `entry` at `at`: the middle button previews, else a
// folder opens and a file toggles.
function click(ctrl, entry, at, middle) {
    ctrl.cursor = at;
    if (middle)
        ctrl.preview(at);
    else if (entry.dir)
        ctrl.enter(entry);
    else
        ctrl.toggle(entry);
}

// Enter: the picks; with none, the file under the cursor, or into the
// folder under it.
function attach(ctrl) {
    if (ctrl.selected.length > 0) {
        ctrl.answered(ctrl.selected.map(e => e.path));
        return;
    }
    const entry = ctrl.entries[ctrl.cursor];
    if (!entry)
        return;
    if (entry.dir)
        ctrl.enter(entry);
    else
        ctrl.answered([entry.path]);
}
