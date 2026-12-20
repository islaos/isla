// Moving the view state around: the mode, the day, and Today. `now` is Clock.now (a JS library cannot read the singleton).
.pragma library
.import "../calendar-days.js" as Days

function setMode(state, m, now) {
    state.closeSearch(true);
    state.closePopover();
    state.mode = m;
    state.cursorShown = false;
    state.monthKeyed = false;
    if (m === "month") {
        const today = Days.dayOf(now);
        const same = today.getMonth() === state.day.getMonth() && today.getFullYear() === state.day.getFullYear();
        state.monthCursor = same ? today : Days.monthStart(state.day);
    }
    if (m !== "agenda") {
        state.cursorId = state.selectedId;
        if (state.pane === "detail")
            state.selectedId = "";
    } else if (state.selectedId === "") {
        state.selectedId = state.defaultSelection();
        state.cursorId = state.selectedId;
    }
    state.revealed(state.selectedId);
}

function setDay(state, date, keepSelection) {
    state.day = Days.dayOf(date);
    state.cursorId = "";
    state.monthCursor = state.day;
    if (state.mode === "agenda" && !keepSelection) {
        const first = state.firstOf(state.day);
        if (first)
            state.selectedId = first;
        state.cursorId = state.selectedId;
    }
    state.revealed(state.selectedId);
}

function goToday(state, now) {
    state.closePopover();
    state.day = Days.dayOf(now);
    state.monthCursor = state.day;
    if (state.mode === "agenda")
        state.selectedId = state.defaultSelection();
    state.cursorId = state.selectedId;
    state.revealed(state.selectedId);
}
