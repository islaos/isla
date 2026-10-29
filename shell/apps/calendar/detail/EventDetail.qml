pragma ComponentBehavior: Bound
// The calendar app's detail pane: hero, Meet, place, room, attendees, description and facts in a scroll, the RSVP footer, and its menus.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.detail.hero
import qs.apps.calendar.detail.rsvp
import qs.services.state
import qs.ui.scroll
import "detail-text.js" as Copy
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

        Column {
            id: column

            width: flick.width - 2
            spacing: 8

            Rise {
                width: parent.width
                key: detail.eventId
                order: 0

                DetailHero {
                    width: parent.width
                    view: detail.view
                    event: detail.event
                    onMore: anchor => more.open(anchor)
                }
            }
            Rise {
                width: parent.width
                key: detail.eventId
                order: 1
                shown: detail.event.meetUrl !== ""

                MeetBlock {
                    width: parent.width
                    view: detail.view
                    event: detail.event
                }
            }
            Rise {
                width: parent.width
                key: detail.eventId
                order: 2
                shown: detail.event.location !== ""

                InfoLine {
                    width: parent.width
                    glyph: G.mapMarker
                    text: detail.event.location

                    PillButton {
                        x: -12
                        small: true
                        ghost: true
                        accentText: true
                        glyph: G.openNew
                        text: "Open in Maps"
                        onClicked: CalendarStore.openMaps(detail.eventId)
                    }
                }
            }
            Rise {
                width: parent.width
                key: detail.eventId
                order: 3
                shown: detail.event.room !== ""

                InfoLine {
                    width: parent.width
                    glyph: G.door
                    text: detail.event.room
                }
            }
            Rise {
                width: parent.width
                key: detail.eventId
                order: 3
                shown: detail.event.focus

                InfoLine {
                    width: parent.width
                    glyph: G.target
                    text: "Focus time · shows as busy"
                }
            }
            Rise {
                width: parent.width
                key: detail.eventId
                order: 4
                shown: (detail.event.attendees || []).length > 0

                People {
                    width: parent.width
                    event: detail.event
                }
            }
            Rise {
                width: parent.width
                key: detail.eventId
                order: 5
                shown: detail.event.description !== ""

                Notes {
                    width: parent.width
                    description: detail.event.description
                }
            }
            Rise {
                width: parent.width
                key: detail.eventId
                order: 6

                Facts {
                    width: parent.width
                    event: detail.event
                }
            }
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
            height: bar.implicitHeight + 11

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.line
            }
            RsvpBar {
                id: bar

                y: 11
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
