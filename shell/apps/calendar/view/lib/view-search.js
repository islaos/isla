// Search mode of the view state: opening it remembers the mode and selection to come back to, typing selects the first hit, closing restores.
.pragma library
.import "../calendar-days.js" as Days

function open(state, text) {
    state.closePopover();
    if (!state.searchOpen) {
        state.prevMode = state.mode;
        state.prevSelectedId = state.selectedId;
        state.searchOpen = true;
    }
    state.setSearch(text || "");
    state.searchFocusRequested();
}

function change(state, text) {
    state.search = text;
    const first = state.resultEvents[0];
    state.selectedId = first ? first.id : "";
    state.cursorId = state.selectedId;
    state.draft = null;
    state.pane = "detail";
}

// Leaves search for the previous mode, on the chosen event's day (silent: just leave).
function close(state, silent) {
    if (!state.searchOpen)
        return false;
    state.searchOpen = false;
    state.search = "";
    state.mode = state.prevMode;
    if (silent)
        return true;
    const picked = state.selected;
    if (picked)
        state.day = Days.dayOf(picked.start);
    else
        state.selectedId = state.prevSelectedId;
    state.cursorId = state.selectedId;
    state.revealed(state.selectedId);
    return true;
}
