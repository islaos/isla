pragma ComponentBehavior: Bound
// The calendar app's detail pane: hero, Meet, place, room, attendees, description and facts in a scroll, the RSVP footer, and its menus.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.detail.hero
import qs.apps.calendar.detail.rsvp
import qs.services.state
import qs.ui.scroll
import "lib/detail-text.js" as Copy
import "../compose/glyphs.js" as G

// Fills the pane (AppFrame gives it the width and height). Reads
// view.selected; every action goes through CalendarStore or the view.
Item {
    id: detail

    required property var view
    readonly property bool has: view.selected !== null && view.selected !== undefined
    readonly property var event: has ? view.selected : Copy.EMPTY
    readonly property string eventId: event.id
    readonly property var account: has && CalendarStore.revision >= 0 ? CalendarStore.account(event.accountId) : null
    readonly property bool readOnly: event.readOnly || (account !== null && account.state === "ics")
    readonly property bool hasFooter: has && !readOnly && Copy.answerable(event)

    Flickable {
        id: flick

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: foot.visible ? foot.top : parent.bottom
        contentHeight: column.implicitHeight + 10
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: detail.has

        DetailBody {
            id: column

            // The mock's 6 px left padding; the right side keeps the 16 px
            // scroll rail clear so nothing sits under its thumb.
            x: 6
            width: flick.width - 22
            host: detail
            onMoreRequested: anchor => more.open(anchor)
        }


        EdgeScroll {}
    }

    Rise {
        id: foot

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        key: detail.eventId
        shown: detail.hasFooter

        Item {
            width: parent.width
            height: bar.implicitHeight + 16

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.line
            }
            RsvpBar {
                id: bar

                y: 8
                width: parent.width
                view: detail.view
                event: detail.event
                onMenu: anchor => rsvpMenu.open(anchor)
            }
        }
    }

    MoreMenu {
        id: more

        view: detail.view
        event: detail.event
    }
    RsvpMenu {
        id: rsvpMenu

        view: detail.view
        bar: bar
    }
}
