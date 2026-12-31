pragma ComponentBehavior: Bound

// The calendar widget: the next event's day and time (S), its title and how soon (Wide), or that day's events (Large).
import QtQuick
import qs.glances.calendar.widgets
import qs.glances.parts
import qs.glances.parts.widget
import qs.services.calendar
import qs.services.state
import "../widgets/fmt.js" as Fmt
import "../glance.js" as Glance

SizedWidget {
    id: widget

    readonly property var next: Calendar.next
    // What the glance says when there is no next event (signed out, syncing, a free day).
    readonly property var model: Glance.glance(Calendar, AgendaClock.now)
    readonly property string quiet: model.mode === "signedOut" ? model.when : model.mode === "loading" ? model.rest : model.title

    smallForm: Component {
        TileStat {
            glyph: widget.next ? "" : CalGlyph.calToday
            value: widget.next ? Fmt.hm(widget.next.start) : widget.quiet
            figure: widget.next ? String(widget.next.start.getDate()) : ""
            title: widget.next ? "" : qsTrId("glances.calendarWidget.calendar")
        }
    }

    wideForm: Component {
        Item {
            Rectangle {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: widget.next !== null
                width: 3
                height: 34
                radius: 2
                color: widget.next?.color || Theme.accent
            }

            WideLine {
                anchors.fill: parent
                anchors.leftMargin: widget.next ? 11 : 0
                title: widget.next ? widget.next.title : widget.quiet
                sub: widget.next ? Fmt.hm(widget.next.start) + ", " + Fmt.rel(widget.next.start.getTime() - AgendaClock.now) : qsTrId("glances.calendarWidget.calendar")
            }
        }
    }

    largeForm: Component {
        CalendarDay {
            next: widget.next
            quiet: widget.quiet
        }
    }
}
