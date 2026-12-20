// The fields of the calendar view state: mode, day, selection, pane, search, popover and sheet, and what derives from them. ViewState adds the functions.
import QtQuick
import qs.services.system
import "view/calendar-days.js" as Days

// The base of ViewState (see there for the contract).
QtObject {
    id: state

    property string mode: "week"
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

    property string prevMode: "week"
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

    // Today is on screen (the Today button is dim then).
    readonly property bool onToday: mode === "agenda" ? Days.sameDay(day, Clock.now) : Days.inView(mode, day, {
        start: Clock.now
    })
}
