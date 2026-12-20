// The view's fresh start and the request that opens it, as plain steps on the ViewState.
.pragma library
.import "../calendar-days.js" as Days

// A fresh app on every open: this week, nothing selected.
function reset(view, now) {
    view.closeSheet();
    view.closePopover();
    view.closeSearch(true);
    view.pane = "detail";
    view.draft = null;
    view.mode = "week";
    view.cursorShown = false;
    view.day = Days.dayOf(now);
    view.monthCursor = view.day;
    view.selectedId = "";
    view.cursorId = "";
}

// IslaState.calendarRequest: { day, mode, eventId, compose, search }.
function apply(view, r) {
    if (r.mode)
        view.setMode(r.mode);
    if (r.day)
        view.setDay(r.day);
    if (r.eventId)
        view.open(r.eventId);
    if (r.search)
        view.openSearch(r.search);
    if (r.compose)
        view.compose(r.compose);
}
