// The calendar app's view state: mode, day, selection, right pane, search, popover and sheet, shared by every part of CalendarView.
import QtQuick
import qs.services.system
import "view/calendar-days.js" as Days
import "compose/deleting.js" as Deleting

// One per CalendarView, passed as `view` to every part (the contract in
// docs/calendar.md). Parts read the properties and call the functions; the
// view draws what they say.
QtObject {
    id: state

    property string mode: "agenda"
    property date day: Days.dayOf(Clock.now)
    property string selectedId: ""
    // Right pane: "detail" | "quick" | "form" | "accounts" | "".
    property string pane: "detail"
    property var draft: null
    property string search: ""
    property bool searchOpen: false
    // "" | "jump" | "calendars" | "picker" (hosted by the view) or a name a pane draws itself.
    property string popover: ""
    property Item popoverAnchor: null
    property string popoverAlign: "left"
    property string sheet: ""
    property var sheetData: null
    // The event the right click menu is for.
    property var menuEvent: null
    // The week's keyboard ring (the event under it) and the month's day cursor.
    property string cursorId: ""
    property bool cursorShown: false
    property date monthCursor: day
    property bool monthKeyed: false

    // The jump popover's "Go to" text; the toolbar's date chip and Calendars button anchor their popovers.
    property string jumpQuery: ""
    property Item jumpAnchor: null
    property Item calendarsAnchor: null

    property string prevMode: "agenda"
    property string prevSelectedId: ""

    readonly property bool searching: searchOpen
    readonly property var selected: CalendarStore.revision >= 0 && selectedId !== "" ? CalendarStore.find(selectedId) : null
    readonly property var results: searchOpen && search.trim() !== "" && CalendarStore.revision >= 0 ? CalendarStore.search(search) : ({
            upcoming: [],
            past: []
        })
    readonly property var resultEvents: results.upcoming.concat(results.past).map(h => h.event)
    readonly property bool paneShown: {
        if (CalendarStore.status === "signedOut" || pane === "" || pane === "quick")
            return false;
        if (pane !== "detail")
            return true;
        return mode === "agenda" || searching || selectedId !== "";
    }

    // Toasts go to the view's overlay; `revealed` scrolls an event into the main column.
    signal toastRequested(string text, string actionLabel, var action)
    signal revealed(string id)
    signal searchFocusRequested
    // A right click on an event: where (in `item`) the menu opens.
    signal menuRequested(var event, Item item, real x, real y)
    // The keyboard goes back to the view (a field is done with it).
    signal keysRequested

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
        if (pane !== "detail") {
            pane = "detail";
            draft = null;
        } else if (mode !== "agenda") {
            selectedId = "";
        }
    }

    function setMode(m) {
        closeSearch(true);
        closePopover();
        mode = m;
        cursorShown = false;
        monthKeyed = false;
        if (m === "month") {
            const today = Days.dayOf(Clock.now);
            monthCursor = today.getMonth() === day.getMonth() && today.getFullYear() === day.getFullYear() ? today : Days.monthStart(day);
        }
        if (m !== "agenda") {
            cursorId = selectedId;
            if (pane === "detail")
                selectedId = "";
        } else if (selectedId === "") {
            selectedId = defaultSelection();
            cursorId = selectedId;
        }
        revealed(selectedId);
    }

    function openJump() {
        jumpQuery = "";
        openPopover("jump", jumpAnchor, "left");
    }

    function openCalendars() {
        openPopover("calendars", calendarsAnchor, "right");
    }

    function setDay(date, keepSelection) {
        day = Days.dayOf(date);
        cursorId = "";
        monthCursor = day;
        if (mode === "agenda" && !keepSelection) {
            const first = firstOf(day);
            if (first)
                selectedId = first;
            cursorId = selectedId;
        }
        revealed(selectedId);
    }

    function step(dir) {
        if (mode === "month")
            setDay(Days.monthStart(day, dir));
        else
            setDay(Days.addDays(day, 7 * dir));
    }

    function goToday() {
        closePopover();
        day = Days.dayOf(Clock.now);
        monthCursor = day;
        if (mode === "agenda")
            selectedId = defaultSelection();
        cursorId = selectedId;
        revealed(selectedId);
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

    function openSearch(text) {
        closePopover();
        if (!searchOpen) {
            prevMode = mode;
            prevSelectedId = selectedId;
            searchOpen = true;
        }
        setSearch(text || "");
        searchFocusRequested();
    }

    function setSearch(text) {
        search = text;
        const first = resultEvents[0];
        selectedId = first ? first.id : "";
        cursorId = selectedId;
        draft = null;
        pane = "detail";
    }

    // Leaves search for the previous mode, on the chosen event's day (silent: just leave).
    function closeSearch(silent) {
        if (!searchOpen)
            return false;
        searchOpen = false;
        search = "";
        mode = prevMode;
        if (silent)
            return true;
        const picked = selected;
        if (picked)
            day = Days.dayOf(picked.start);
        else
            selectedId = prevSelectedId;
        cursorId = selectedId;
        revealed(selectedId);
        return true;
    }

    function openPopover(name, anchor, align) {
        if (popover === name && popoverAnchor === anchor) {
            closePopover();
            return;
        }
        popoverAnchor = anchor || null;
        popoverAlign = align || "left";
        popover = name;
    }

    function closePopover() {
        if (popover === "")
            return false;
        popover = "";
        popoverAnchor = null;
        return true;
    }

    function openSheet(name, data) {
        closePopover();
        sheetData = data === undefined ? null : data;
        sheet = name;
    }

    function closeSheet() {
        if (sheet === "")
            return false;
        sheet = "";
        sheetData = null;
        return true;
    }

    // Esc: sheet, popover, search, pane, else false (the view closes).
    function closeTop() {
        if (closeSheet() || closePopover() || closeSearch(false))
            return true;
        if (pane !== "detail" || (mode !== "agenda" && selectedId !== "")) {
            closePane();
            return true;
        }
        return false;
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
}
