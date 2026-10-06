pragma ComponentBehavior: Bound

// The right pane (340, a 1 px line on its left, padding 12): event details, quick add or the form; opens 0 to 340 in 300 ms, over the month it slides in.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.accounts
import qs.apps.calendar.compose
import qs.apps.calendar.detail
import qs.apps.calendar.view.kit
import qs.services.state
import "kit/glyphs.js" as G

Item {
    id: pane

    required property var view
    // Over the month the pane slides above the grid instead of taking width.
    readonly property bool floating: view.mode === "month" && !view.searching
    readonly property bool open: view.paneShown
    readonly property int motion: Theme.reducedMotion ? 0 : 300
    readonly property string kind: CalendarStore.status === "loading" ? "loading" : view.pane === "detail" ? (view.selected ? "detail" : "empty") : view.pane
    // The pane's focus target (forms take the keyboard).
    readonly property Item content: loader.item as Item

    // The width it takes in the body's row.
    width: floating ? 0 : (open ? 340 : 0)
    clip: !floating

    Behavior on width {
        NumberAnimation {
            duration: pane.motion
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        id: surface

        x: pane.floating ? (pane.open ? -340 : 40) : 0
        width: 340
        height: pane.height
        color: Theme.sheet
        visible: pane.open || x < 40 || pane.width > 0

        Behavior on x {
            NumberAnimation {
                duration: pane.motion
                easing.type: Easing.OutCubic
            }
        }

        // The float's shadow over the grid (-18 px, 36 px blur).
        Rectangle {
            x: -36
            width: 36
            height: parent.height
            visible: pane.floating
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0
                    color: "transparent"
                }
                GradientStop {
                    position: 1
                    color: Theme.shadow
                }
            }
        }
        Rectangle {
            width: 1
            height: parent.height
            visible: !pane.floating
            color: Theme.line
        }

        Loader {
            id: loader

            x: pane.floating ? 14 : 13
            width: 340 - x
            height: parent.height
            sourceComponent: ({
                    loading: loading,
                    empty: empty,
                    detail: detail,
                    quick: quick,
                    form: form,
                    accounts: accounts
                })[pane.kind] || null
        }
    }

    Component {
        id: detail

        EventDetail {
            view: pane.view
        }
    }
    Component {
        id: quick

        QuickAdd {
            view: pane.view
        }
    }
    Component {
        id: form

        EventForm {
            view: pane.view
        }
    }
    Component {
        id: accounts

        AccountsPanel {
            view: pane.view
        }
    }
    Component {
        id: empty

        EmptyState {
            glyph: G.calBlank
            title: pane.view.searching ? "Nothing found" : "No event selected"
            text: pane.view.searching ? "Try another word." : "Pick an event to see its details."
        }
    }
    Component {
        id: loading

        Column {
            topPadding: 2
            spacing: 12

            Rectangle {
                width: parent.width
                height: 118
                radius: 20
                color: Theme.fill
            }
            Skeleton {
                width: parent.width
                rows: 5
            }
        }
    }
}
