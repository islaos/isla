pragma ComponentBehavior: Bound

// Agenda mode: the day in view and the next 28 days with events, sticky day headers, the now line, rows that select into the pane.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.apps.calendar.view.rows
import qs.services.state
import qs.services.system
import qs.ui.motion
import qs.ui.scroll
import "agenda-items.js" as Items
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
        catchUp.next = -1;
        catchUp.restart();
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
        if (event.key !== Qt.Key_Up && event.key !== Qt.Key_Down)
            return false;
        const ids = rowIds;
        if (!ids.length)
            return false;
        const i = ids.indexOf(view.selectedId);
        const j = Math.max(0, Math.min(ids.length - 1, i + (event.key === Qt.Key_Down ? 1 : -1)));
        view.select(ids[j]);
        return true;
    }

    // Scrolls an event's row into view, below the sticky header.
    function reveal(id) {
        const i = items.findIndex(x => x.kind === "row" && x.event.id === id);
        const item = i >= 0 ? itemAtIndex(i) : null;
        if (!item)
            return;
        const top = item.y - 32 - 12;
        const bottom = item.y + item.height + 12;
        if (top < contentY)
            contentY = Math.max(originY, top);
        else if (bottom > contentY + height)
            contentY = bottom - height;
    }

    function revealFresh() {
        positionViewAtBeginning();
        if (view.selectedId !== "")
            reveal(view.selectedId);
    }

    // The day whose rows are at the top keeps its header pinned until the next header pushes it out.
    function sticky() {
        const i = indexAt(0, contentY + 1);
        let h = i;
        while (h > 0 && items[h] && items[h].kind !== "head")
            h--;
        const head = h >= 0 ? itemAtIndex(h) : null;
        if (i < 0 || !head || head.y >= contentY) {
            stickyDay = null;
            return;
        }
        let n = i + 1;
        while (n < items.length && items[n].kind !== "head")
            n++;
        const next = n < items.length ? itemAtIndex(n) : null;
        stickyPush = next ? Math.min(0, next.y - contentY - 32) : 0;
        stickyDay = items[h].day;
    }

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: 100000
    model: items
    onContentYChanged: sticky()

    MotionPane {
        parent: list
    }

    delegate: Loader {
        id: slot

        required property var modelData
        readonly property string kind: modelData.kind
        // The minute this slot shows: the list's on screen, else the one
        // catchUp last gave it (taken once on creation, not bound).
        property var lagNow: null
        readonly property date rowNow: list.seen || !lagNow ? list.now : lagNow

        Component.onCompleted: lagNow = list.now

        width: list.width
        height: (item as Item)?.height ?? 8
        sourceComponent: kind === "head" ? headComponent : kind === "row" ? rowComponent : kind === "now" ? nowComponent : kind === "none" ? noneComponent : null

        Component {
            id: headComponent

            DayHeader {
                day: slot.modelData.day
                now: slot.rowNow
            }
        }
        Component {
            id: rowComponent

            EventRow {
                event: slot.modelData.event
                now: slot.rowNow
                selected: list.view.selectedId === slot.modelData.event.id
                onClicked: list.view.select(slot.modelData.event.id)
            }
        }
        Component {
            id: nowComponent

            NowLine {
                barX: 20 + clock.column
            }
        }
        Component {
            id: noneComponent

            Text {
                leftPadding: 30 + clock.column
                topPadding: 6
                bottomPadding: 10
                text: Days.sameDay(slot.modelData.day, slot.rowNow) ? "Nothing scheduled today" : "Nothing scheduled"
                font.family: Theme.font
                font.pointSize: Theme.pt(12.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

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

    Connections {
        target: list.view

        function onRevealed(id) {
            Qt.callLater(list.reveal, id);
        }
        function onDayChanged() {
            list.rebuild(false);
        }
    }
    Connections {
        target: CalendarStore

        function onRevisionChanged() {
            list.rebuild(true);
        }
    }

    // Closed: the minute's work spread over frames, the items first (only
    // rebuilt when the minute moves them), then `chunk` slots per step.
    Timer {
        id: catchUp

        readonly property int chunk: 16
        property int next: -1

        interval: 16
        repeat: true
        onTriggered: {
            if (next < 0) {
                list.minuteTick();
                next = 0;
                return;
            }
            const end = Math.min(next + chunk, list.count);
            for (; next < end; next++) {
                const slot = list.itemAtIndex(next);
                if (slot)
                    slot.lagNow = list.now;
            }
            if (next >= list.count)
                stop();
        }
    }

    Component.onCompleted: rebuild(false)

    EdgeScroll {}
}
