// The calendar app's view state: the fields (ViewFields) and the functions that move them, shared by every part of CalendarView.
import QtQuick
import qs.services.system
import "view/calendar-days.js" as Days
import "view/lib/view-search.js" as Search
import "view/lib/view-nav.js" as Nav
import "view/lib/view-layers.js" as Layers
import "compose/deleting.js" as Deleting

// One per CalendarView, passed as `view` to every part (the contract in
// docs/calendar.md). Parts read the properties and call the functions; the
// view draws what they say.
ViewFields {
    id: state

    function select(id) {
        const ev = id ? CalendarStore.find(id) : null;
        selectedId = ev ? ev.id : "";
        cursorId = selectedId;
        draft = null;
        pane = "detail";
        if (ev && !searching && !inView(ev))
            day = Days.dayOf(ev.start);
        if (ev)
            revealed(ev.id);
    }

    // From outside (a glance, IPC): the event's day in the current mode, selected.
    function open(id) {
        const ev = CalendarStore.find(id);
        if (!ev)
            return;
        closeSearch(true);
        day = Days.dayOf(ev.start);
        select(id);
    }

    function closePane() {
        Layers.closePane(state);
    }

    function setMode(m) {
        Nav.setMode(state, m, Clock.now);
    }

    function openJump() {
        jumpQuery = "";
        openPopover("jump", jumpAnchor, "left");
    }

    function openCalendars() {
        openPopover("calendars", calendarsAnchor, "right");
    }

    function setDay(date, keepSelection) {
        Nav.setDay(state, date, keepSelection);
    }

    function step(dir) {
        if (mode === "month")
            setDay(Days.monthStart(day, dir));
        else
            setDay(Days.addDays(day, 7 * dir));
    }

    function goToday() {
        Nav.goToday(state, Clock.now);
    }

    function jump(date) {
        closePopover();
        setDay(date);
    }

    // A day of the month grid opens the agenda there.
    function openDay(date) {
        mode = "agenda";
        setDay(date);
    }

    function compose(kind, initial) {
        closeSearch(true);
        closePopover();
        draft = initial || null;
        pane = kind;
    }

    function edit() {
        const ev = selected;
        if (ev && !ev.readOnly)
            compose("form", {
                id: ev.id
            });
    }

    // Delete: see compose/deleting.js.
    function remove() {
        Deleting.remove(state, CalendarStore);
    }

    function join() {
        const ev = selected;
        if (ev && ev.meetUrl && !ev.allDay)
            CalendarStore.join(ev.id);
    }

    function openPopover(name, anchor, align) {
        Layers.openPopover(state, name, anchor, align);
    }

    function closePopover() {
        return Layers.closePopover(state);
    }

    function openSheet(name, data) {
        Layers.openSheet(state, name, data);
    }

    function closeSheet() {
        return Layers.closeSheet(state);
    }

    // Esc: sheet, popover, search, pane, else false (the view closes).
    function closeTop() {
        return Layers.closeTop(state);
    }

    function toast(text, actionLabel, action) {
        toastRequested(text, actionLabel || "", action || null);
    }

    // The default selection: the next event from now, or the first of the day in view.
    function defaultSelection() {
        const next = Days.sameDay(day, Clock.now) ? CalendarStore.nextEvent : null;
        return next ? next.id : firstOf(day);
    }

    function firstOf(date) {
        return Days.firstId(CalendarStore.eventsOn(date));
    }

    function inView(ev) {
        return Days.inView(mode, day, ev);
    }

    function openSearch(text) {
        Search.open(state, text);
    }

    function setSearch(text) {
        Search.change(state, text);
    }

    // Leaves search for the previous mode, on the chosen event's day (silent: just leave).
    function closeSearch(silent) {
        return Search.close(state, silent);
    }
}
