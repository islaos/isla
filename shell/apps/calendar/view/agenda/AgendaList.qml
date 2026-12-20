pragma ComponentBehavior: Bound

// Agenda mode: the day in view and the next 28 days with events, sticky day headers, the now line, rows that select into the pane.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.agenda.sync
import qs.apps.calendar.view.kit
import qs.services.system
import qs.ui.motion
import qs.ui.scroll
import "agenda-items.js" as Items
import "sync/sticky.js" as Sticky
import "../calendar-days.js" as Days

ListView {
    id: list

    required property var view

    property var items: []
    readonly property var rowIds: items.filter(x => x.kind === "row").map(x => x.event.id)
    // The sticky header: the day at the top and how far the next header pushes it up.
    property var stickyDay: null
    property real stickyPush: 0
    // The minute the rows and headers show (Clock.now), and the one `items` was built at.
    property date now: Clock.now
    property date builtAt: new Date(0)
    // On screen (shown and in a window) the rows follow `now` as the
    // minute turns. Closed, they keep their minute and `catchUp` brings
    // them to the new one a few per frame, so the turn costs no frame.
    readonly property bool seen: visible && Window.window !== null

    onNowChanged: {
        if (seen) {
            minuteTick();
            return;
        }
        catchUp.begin();
    }
    // Opened before a catch-up ended: the rows take `now` through their
    // binding; the items are rebuilt only if the minute moved them.
    onSeenChanged: {
        if (seen && builtAt.getTime() !== now.getTime())
            minuteTick();
    }

    // Rebuilds the rows; `keep` holds the scroll (a sync or the minute tick), else it starts fresh.
    function rebuild(keep) {
        const y = contentY;
        builtAt = now;
        items = Items.build(view.day, now, d => CalendarStore.eventsOn(d));
        if (keep)
            contentY = Math.min(y, Math.max(originY, contentHeight - height));
        else
            Qt.callLater(revealFresh);
        Qt.callLater(sticky);
    }

    // A new minute moves the list only on a new day or when one of today's
    // events starts (the now line passes it, agenda-items.js); otherwise the
    // build would give the same items and recreate every row for nothing.
    function minuteTick() {
        const last = builtAt;
        if (last.getTime() === 0)
            return;
        const moved = !Days.sameDay(last, now) || items.some(x => x.kind === "row" && !x.event.allDay && x.event.start > last && x.event.start <= now);
        if (moved)
            rebuild(true);
        else
            builtAt = now;
    }

    // Up and Down walk the rows; the pane follows.
    function handleKey(event) {
        const id = Sticky.step(rowIds, view.selectedId, event.key);
        if (id === null)
            return false;
        view.select(id);
        return true;
    }

    // Scrolls an event's row into view, below the sticky header.
    function reveal(id) {
        const i = items.findIndex(x => x.kind === "row" && x.event.id === id);
        const item = i >= 0 ? itemAtIndex(i) : null;
        if (item)
            contentY = Sticky.scrollTo(item, contentY, height, originY);
    }

    function revealFresh() {
        positionViewAtBeginning();
        if (view.selectedId !== "")
            reveal(view.selectedId);
    }

    // The day whose rows are at the top keeps its header pinned until the next header pushes it out.
    function sticky() {
        const s = Sticky.find(list);
        stickyDay = s.day;
        stickyPush = s.push;
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: 100000
    model: items
    onContentYChanged: sticky()

    MotionPane {
        parent: list
    }

    delegate: AgendaSlot {
        agenda: list
    }

    readonly property alias clock: clock

    ClockWidth {
        id: clock
    }

    footer: AgendaEnd {
        width: list.width
    }

    DayHeader {
        y: list.stickyPush
        z: 2
        width: list.width
        visible: list.stickyDay !== null
        day: list.stickyDay || new Date(0)
        now: list.now
    }

    AgendaSync {
        list: list
    }

    CatchUp {
        id: catchUp

        list: list
    }

    Component.onCompleted: rebuild(false)

    EdgeScroll {}
}
