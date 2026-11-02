pragma ComponentBehavior: Bound

// Week mode: Sunday-first days from 00:00 to 24:00 at 40 px an hour, the all-day band, overlap lanes across accounts, arrow-key cursor.
import QtQuick
import qs.apps.calendar
import qs.services.state
import qs.services.system
import qs.ui.scroll
import "week-layout.js" as Layout
import "../calendar-days.js" as Days

Item {
    id: week

    required property var view

    readonly property var days: Days.weekOf(view.day)
    readonly property real columnWidth: (width - 44) / 7

    // Up/Down: previous or next event that day; Left/Right: the nearest event on the next day with events; Enter opens it.
    function handleKey(event) {
        const k = event.key;
        if ([Qt.Key_Up, Qt.Key_Down, Qt.Key_Left, Qt.Key_Right, Qt.Key_Return, Qt.Key_Enter].indexOf(k) < 0)
            return false;
        const per = days.map(d => CalendarStore.eventsOn(d).filter(x => !x.allDay && Days.sameDay(x.start, d)));
        const cur = CalendarStore.find(view.cursorId || view.selectedId);
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (cur)
                view.select(cur.id);
            return !!cur;
        }
        const next = step(per, cur, k);
        if (!next)
            return true;
        if (view.selectedId !== "" && view.paneShown) {
            view.select(next.id);
        } else {
            view.cursorId = next.id;
            view.cursorShown = true;
            reveal(next.id);
        }
        return true;
    }

    function step(per, cur, k) {
        const di = cur ? days.findIndex(d => Days.sameDay(d, cur.start)) : -1;
        if (di < 0) {
            const all = [].concat(...per);
            return all.find(x => x.end > Clock.now) || all[0] || null;
        }
        if (k === Qt.Key_Up || k === Qt.Key_Down) {
            const list = per[di];
            const i = list.findIndex(x => x.id === cur.id);
            return list[Math.max(0, Math.min(list.length - 1, i + (k === Qt.Key_Down ? 1 : -1)))] || cur;
        }
        const dir = k === Qt.Key_Right ? 1 : -1;
        const t = Days.minutesOf(cur.start);
        for (let j = di + dir; j >= 0 && j < 7; j += dir) {
            if (per[j].length)
                return per[j].reduce((a, b) => Math.abs(Days.minutesOf(b.start) - t) < Math.abs(Days.minutesOf(a.start) - t) ? b : a);
        }
        return cur;
    }

    // Scrolls an event's block into view with 64 px to spare.
    function reveal(id) {
        const ev = id ? CalendarStore.find(id) : null;
        if (!ev || ev.allDay)
            return;
        const top = 8 + (Days.minutesOf(ev.start) - Layout.H0 * 60) / 60 * Layout.HH;
        const bottom = top + Math.max(18, Days.lengthMin(ev) / 60 * Layout.HH);
        if (top - 64 < scroller.contentY)
            scroller.contentY = Math.max(0, top - 64);
        else if (bottom + 64 > scroller.contentY + scroller.height)
            scroller.contentY = Math.min(scroller.contentHeight - scroller.height, bottom + 64 - scroller.height);
    }

    // A fresh week opens with the selection (or now) a third of the way down.
    function revealFresh() {
        const sel = view.selected;
        const ref = sel && !sel.allDay ? sel.start : Clock.now;
        scroller.contentY = Layout.openY(ref, scroller.height, scroller.contentHeight);
    }

    WeekHead {
        id: head

        days: week.days
        columnWidth: week.columnWidth
    }

    AllDayBand {
        id: band

        anchors.top: head.bottom
        width: parent.width
        view: week.view
        days: week.days
        columnWidth: week.columnWidth
    }

    Flickable {
        id: scroller

        anchors.top: band.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: 8 + (Layout.H1 - Layout.H0) * Layout.HH + 8

        Item {
            id: hours

            y: 8
            width: scroller.width
            height: (Layout.H1 - Layout.H0) * Layout.HH

            Repeater {
                model: Layout.H1 - Layout.H0

                Item {
                    required property int index

                    y: index * Layout.HH
                    width: parent.width
                    height: Layout.HH

                    Rectangle {
                        x: 44
                        width: parent.width - 44
                        height: 1
                        color: Theme.line
                    }
                    Text {
                        visible: parent.index > 0
                        anchors.right: parent.left
                        anchors.rightMargin: -36
                        anchors.verticalCenter: parent.top
                        text: Days.hourLabel(Layout.H0 + parent.index)
                        font.family: Theme.font
                        font.pointSize: Theme.pt(10.5)
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                }
            }
            Rectangle {
                x: 44
                anchors.bottom: parent.bottom
                width: parent.width - 44
                height: 1
                color: Theme.line
            }

            Repeater {
                model: week.days

                WeekColumn {
                    required property var modelData
                    required property int index

                    x: 44 + index * week.columnWidth
                    width: week.columnWidth
                    height: hours.height
                    view: week.view
                    day: modelData
                }
            }
        }

        EdgeScroll {}
    }

    Connections {
        target: week.view

        function onRevealed(id) {
            Qt.callLater(week.reveal, id);
        }
    }
    onDaysChanged: Qt.callLater(revealFresh)
    Component.onCompleted: Qt.callLater(revealFresh)
}
