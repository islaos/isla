pragma ComponentBehavior: Bound
// The delete sheet: "Delete "<title>"?", where it leaves (or the invite's "replies No"), the event card, the scope for a series, Notify guests, then the Undo toast.
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import qs.apps.calendar.compose.sheets
import qs.services.state
import "../core/dates.js" as Dates
import "deleting.js" as Deleting
import "glyphs.js" as G

SheetCard {
    id: sheet

    required property var view
    readonly property var event: view.sheetData ? view.sheetData.event : null
    readonly property var people: event ? event.attendees || [] : []
    readonly property bool organizer: people.length === 0 || people.some(p => p.self && p.organizer)
    readonly property var guests: people.filter(p => !p.self)
    readonly property var host: people.find(p => p.organizer) || null
    readonly property bool recurring: !!event && event.recurring
    property bool busy: false

    function confirm() {
        if (!event || busy)
            return;
        busy = true;
        Deleting.run(view, CalendarStore, event, recurring ? scope.value : "instance", notifyRow.visible && notifyRow.checked, () => {
            sheet.busy = false;
        });
    }

    glyph: G.trash
    danger: true
    title: event ? "Delete \"" + event.title + "\"?" : ""
    text: !event ? "" : !organizer ? "You were invited by " + (host ? Dates.first(host.name) : "someone else") + ". Deleting removes it from your calendar and replies No." : "It leaves the " + event.calendar + " calendar of " + event.account + (recurring ? "." : ", on every device.")
    onDismissed: view.closeSheet()
    onAccepted: confirm()

    EventCard {
        width: parent.width
        visible: sheet.event !== null
        event: sheet.event || ({
                title: "",
                start: new Date(0),
                end: new Date(0),
                allDay: false,
                color: Theme.accent,
                calendar: "",
                accountGlyph: ""
            })
    }
    Text {
        visible: sheet.recurring
        width: parent.width
        text: sheet.event ? "This event repeats (" + sheet.event.recurrenceText.toLowerCase() + ")" : ""
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pointSize: Theme.pt(11.5)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
    ScopeList {
        id: scope

        visible: sheet.recurring
        width: parent.width
        focus: sheet.recurring
    }
    NotifyRow {
        id: notifyRow

        visible: sheet.organizer && sheet.guests.length > 0
        width: parent.width
        count: sheet.guests.length
    }

    actions: [
        PillButton {
            ghost: true
            text: "Cancel"
            onClicked: sheet.view.closeSheet()
        },
        PillButton {
            danger: true
            glyph: G.trash
            text: "Delete"
            available: !sheet.busy
            onClicked: sheet.confirm()
        }
    ]

    Loader {
        visible: false
        active: Quickshell.env("ISLA_DEV") === "1"
        source: Quickshell.shellPath("dev/calendar/ViewHook.qml")
        onLoaded: {
            item.name = "delete";
            item.screen = "";
            item.view = sheet;
        }
    }
}
