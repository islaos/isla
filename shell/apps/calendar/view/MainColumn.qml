pragma ComponentBehavior: Bound

// The app's main column: the mode in view (agenda, week, month), search results, the first-sync skeleton or the signed-out state.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.view.agenda
import qs.apps.calendar.view.kit
import qs.apps.calendar.view.month
import qs.apps.calendar.view.search
import qs.apps.calendar.view.week
import qs.services.state
import "calendar-days.js" as Days
import "kit/glyphs.js" as G

Item {
    id: main

    required property var view

    // "signedOut" | "loading" | "search" | "empty" | the mode.
    readonly property string kind: CalendarStore.status === "signedOut" ? "signedOut" : CalendarStore.status === "loading" ? "loading" : view.searching ? "search" : agendaEmpty ? "empty" : view.mode
    // Nothing in the next 7 days from the day in view.
    readonly property bool agendaEmpty: view.mode === "agenda" && CalendarStore.revision >= 0 && CalendarStore.eventsBetween(view.day, Days.addDays(view.day, 7)).length === 0

    // The loaded mode (untyped: each has its own handleKey).
    readonly property var mode: loader.item

    signal connectWanted

    // The mode's own keys (rows, cursor); true when it used the key.
    function handleKey(event) {
        const item = main.mode;
        return !!item && typeof item.handleKey === "function" && item.handleKey(event);
    }

    Loader {
        id: loader

        width: parent.width
        height: parent.height
        sourceComponent: ({
                signedOut: signedOut,
                loading: loading,
                empty: empty,
                search: search,
                agenda: agenda,
                week: week,
                month: month
            })[main.kind] || null

        // A fade-and-rise entrance on every swap (280 ms OutCubic).
        onLoaded: {
            if (Theme.reducedMotion)
                return;
            enter.restart();
        }

        NumberAnimation {
            id: enter

            target: loader
            property: "y"
            from: 6
            to: 0
            duration: 280
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: loader
            property: "opacity"
            from: 0
            to: 1
            duration: 280
            easing.type: Easing.OutCubic
            running: enter.running
        }
    }

    Component {
        id: agenda

        AgendaList {
            view: main.view
        }
    }
    Component {
        id: week

        WeekGrid {
            view: main.view
        }
    }
    Component {
        id: month

        MonthGrid {
            view: main.view
        }
    }
    Component {
        id: search

        SearchList {
            view: main.view
        }
    }
    Component {
        id: loading

        AgendaLoading {}
    }
    Component {
        id: empty

        AgendaEmpty {
            view: main.view
        }
    }
    Component {
        id: signedOut

        EmptyState {
            big: true
            glyph: G.calAccount
            title: qsTrId("calendar.mainColumn.noCalendarAccounts")
            text: qsTrId("calendar.mainColumn.addAGoogleAccountTo")
            action: qsTrId("calendar.mainColumn.addAccount")
            actionGlyph: G.plus
            onActivated: main.connectWanted()
        }
    }
}
