pragma ComponentBehavior: Bound
// The detail pane's scrolled body: hero, Meet, place, room, focus, attendees, description and facts, each rising in turn.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.detail.hero
import qs.apps.calendar.detail.rsvp
import "../compose/glyphs.js" as G

Column {
    id: column

    required property var host

    signal moreRequested(Item anchor)

    spacing: 8

    Rise {
        width: parent.width
        key: column.host.eventId
        order: 0

        DetailHero {
            width: parent.width
            view: column.host.view
            event: column.host.event
            onMore: anchor => column.moreRequested(anchor)
        }
    }
    Rise {
        width: parent.width
        key: column.host.eventId
        order: 1
        shown: column.host.event.meetUrl !== ""

        MeetBlock {
            width: parent.width
            view: column.host.view
            event: column.host.event
        }
    }
    Rise {
        width: parent.width
        key: column.host.eventId
        order: 2
        shown: column.host.event.location !== ""

        InfoLine {
            width: parent.width
            glyph: G.mapMarker
            text: column.host.event.location

            PillButton {
                x: -12
                small: true
                ghost: true
                accentText: true
                glyph: G.openNew
                text: qsTrId("calendar.detailBody.openInMaps")
                onClicked: CalendarStore.openMaps(column.host.eventId)
            }
        }
    }
    Rise {
        width: parent.width
        key: column.host.eventId
        order: 3
        shown: column.host.event.room !== ""

        InfoLine {
            width: parent.width
            glyph: G.door
            text: column.host.event.room
        }
    }
    Rise {
        width: parent.width
        key: column.host.eventId
        order: 3
        shown: column.host.event.focus

        InfoLine {
            width: parent.width
            glyph: G.target
            text: qsTrId("calendar.detailBody.focusTimeShowsAsBusy")
        }
    }
    Rise {
        width: parent.width
        key: column.host.eventId
        order: 4
        shown: (column.host.event.attendees || []).length > 0

        People {
            width: parent.width
            event: column.host.event
        }
    }
    Rise {
        width: parent.width
        key: column.host.eventId
        order: 5
        shown: column.host.event.description !== ""

        Notes {
            width: parent.width
            description: column.host.event.description
        }
    }
    Rise {
        width: parent.width
        key: column.host.eventId
        order: 6

        Facts {
            width: parent.width
            event: column.host.event
        }
    }
}
