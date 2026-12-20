// The layers over the view: popover, sheet, the right pane, and Esc closing the topmost one.
.pragma library

function openPopover(state, name, anchor, align) {
    if (state.popover === name && state.popoverAnchor === anchor) {
        state.closePopover();
        return;
    }
    state.popoverAnchor = anchor || null;
    state.popoverAlign = align || "left";
    state.popover = name;
}

function closePopover(state) {
    if (state.popover === "")
        return false;
    state.popover = "";
    state.popoverAnchor = null;
    return true;
}

function openSheet(state, name, data) {
    state.closePopover();
    state.sheetData = data === undefined ? null : data;
    state.sheet = name;
}

function closeSheet(state) {
    if (state.sheet === "")
        return false;
    state.sheet = "";
    state.sheetData = null;
    return true;
}

function closePane(state) {
    if (state.pane !== "detail") {
        state.pane = "detail";
        state.draft = null;
    } else if (state.mode !== "agenda") {
        state.selectedId = "";
    }
}

// Esc: sheet, popover, search, pane, else false (the view closes).
function closeTop(state) {
    if (state.closeSheet() || state.closePopover() || state.closeSearch(false))
        return true;
    if (state.pane !== "detail" || (state.mode !== "agenda" && state.selectedId !== "")) {
        state.closePane();
        return true;
    }
    return false;
}
