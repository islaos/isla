pragma ComponentBehavior: Bound

// Agenda mode: the day in view and the next 28 days with events, sticky day headers, the now line, rows that select into the pane.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.kit
import qs.apps.calendar.view.rows
import qs.services.state
import qs.services.system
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

    // Rebuilds the rows; `keep` holds the scroll (a sync or the minute tick), else it starts fresh.
    function rebuild(keep) {
        const y = contentY;
        items = Items.build(view.day, Clock.now, d => CalendarStore.eventsOn(d));
        if (keep)
            contentY = Math.min(y, Math.max(originY, contentHeight - height));
        else
            Qt.callLater(revealFresh);
        Qt.callLater(sticky);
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

    delegate: Loader {
        id: slot

        required property var modelData
        readonly property string kind: modelData.kind

        width: list.width
        height: (item as Item)?.height ?? 8
        sourceComponent: kind === "head" ? headComponent : kind === "row" ? rowComponent : kind === "now" ? nowComponent : kind === "none" ? noneComponent : null

        Component {
            id: headComponent

            DayHeader {
                day: slot.modelData.day
            }
        }
        Component {
            id: rowComponent

            EventRow {
                event: slot.modelData.event
                now: Clock.now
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
                text: Days.sameDay(slot.modelData.day, Clock.now) ? "Nothing scheduled today" : "Nothing scheduled"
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
    Connections {
        target: Clock

        function onNowChanged() {
            list.rebuild(true);
        }
    }

    Component.onCompleted: rebuild(false)
}
