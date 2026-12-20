pragma ComponentBehavior: Bound

// An open row's details inline in the Agenda card: time and length, place and room, overlaps, who accepted, the RSVP, and Join, Copy link, Details.
import QtQuick
import QtQuick.Layouts
import qs.glances.calendar.card.list.peek
import qs.glances.calendar.widgets
import qs.services.calendar
import qs.services.state
import qs.ui
import "../../widgets/fmt.js" as Fmt

// Fill, radius 0 0 14 14 (continues the open row), padding 2 10 10 60,
// gap 8, margin-bottom 4, 12.5 px ink dim. Up to 2 overlap lines in danger
// ("Overlaps 2:30 PM <short title> <account>"); the people line counts the
// other attendees; the actions are 28 px.
Item {
    id: peek

    // The model's peek item: event, soon, invite, asked, response, conflicts.
    property var item
    // The bars' x: the content starts there (60 with the 40 px time column).
    property real inset: 60

    signal answered(string response)

    readonly property var event: item.event

    implicitHeight: body.implicitHeight + 2 + 4

    Rectangle {
        width: parent.width
        height: parent.height - 4
        radius: 14
        topLeftRadius: 0
        topRightRadius: 0
        color: Theme.fill
    }

    Column {
        id: body

        x: peek.inset
        y: 2
        width: parent.width - peek.inset - 10
        spacing: 8
        bottomPadding: 10

        PeekLine {
            glyph: CalGlyph.clockOutline

            Line {
                tnum: true
                text: Fmt.span(peek.event) + " · " + Fmt.dur(Fmt.lengthOf(peek.event))
            }
        }
        PeekLine {
            visible: !!peek.event.location
            glyph: CalGlyph.mapMarker

            Line {
                text: peek.event.location || ""
            }
        }
        PeekLine {
            visible: !!peek.event.room
            glyph: CalGlyph.door

            Line {
                text: peek.event.room || ""
            }
        }
        Repeater {
            model: peek.item.conflicts

            delegate: PeekConflict {
                width: body.width
            }
        }
        PeekPeople {
            width: body.width
            event: peek.event
        }
        RsvpBlock {
            visible: peek.item.invite || peek.item.asked
            item: peek.item
            onAnswered: response => peek.answered(response)
        }
        PeekActions {
            width: body.width
            event: peek.event
            soon: peek.item.soon
        }
    }

    // A text that fills the rest of its line and elides.
    component Line: CalText {
        Layout.fillWidth: true
        size: 12.5
        color: Theme.inkDim
        elide: Text.ElideRight
    }

    // A text that never shrinks.
    component Fixed: CalText {
        Layout.minimumWidth: implicitWidth
        size: 12.5
        color: Theme.inkDim
    }
}
