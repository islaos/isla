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
import qs.services.system
import "calendar-days.js" as Days
import "kit/glyphs.js" as G

Item {
    id: main

    required property var view

    // "signedOut" | "loading" | "search" | the mode.
    readonly property string kind: CalendarStore.status === "signedOut" ? "signedOut" : CalendarStore.status === "loading" ? "loading" : view.searching ? "search" : view.mode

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

        Column {
            Text {
                height: 32
                leftPadding: 10
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.StyledText
                text: "<b><font color=\"" + Theme.ink + "\">Today</font></b>&nbsp;" + Days.dayHead(Clock.now, Clock.now).rest
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
            Skeleton {
                width: parent.width
                rows: 8
            }
        }
    }
    Component {
        id: signedOut

        EmptyState {
            big: true
            glyph: G.calAccount
            title: "No account connected"
            text: "Isla reads the Google accounts in the system's Online Accounts panel."
            action: "Connect Google account"
            actionGlyph: G.accountPlus
            onActivated: main.connectWanted()
        }
    }
}
