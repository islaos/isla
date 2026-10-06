// The browser's own keys, ahead of the view's key model: queue reorder and remove, filter cycling, open and back.
.pragma library
.import "pages.js" as Pages

function isAlt(event) {
    return (event.modifiers & Qt.AltModifier) !== 0;
}

// Tab and Shift+Tab cycle the type filters while a query is typed.
function cycleFilter(b, event) {
    const back = event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) !== 0;
    b.setFilter(Pages.cycle(Pages.FILTERS, b.filter, back ? -1 : 1));
    return true;
}

// Keys outside the field: Delete removes a queued row, Right opens the
// selected row, Left and Backspace go back from a drill-in.
function listKey(b, key) {
    const row = b.selectedRow;
    if (key === Qt.Key_Delete && row && row.inQueue !== undefined) {
        b.removeSelected();
        return true;
    }
    if (key === Qt.Key_Right) {
        b.open(b.selected);
        return true;
    }
    return (key === Qt.Key_Left || key === Qt.Key_Backspace) && b.back();
}

// `b` is the Browser. Returns true when the key was taken: Alt+Up/Down
// moves a queued row, Tab cycles filters during a search, then listKey.
// Inside a drill-in the field still holds the search left behind, so Left
// steps back from there too instead of moving its cursor.
function handle(b, event, inField) {
    const key = event.key;
    if (isAlt(event) && (key === Qt.Key_Up || key === Qt.Key_Down))
        return b.moveQueued(key === Qt.Key_Down ? 1 : -1);
    if ((key === Qt.Key_Tab || key === Qt.Key_Backtab) && b.query !== "" && b.depth === 1)
        return cycleFilter(b, event);
    if (inField)
        return key === Qt.Key_Left && b.depth > 1 && b.back();
    return listKey(b, key);
}
