// The RSVP bar's ⋮ menu: add or edit the note, and Propose a new time (the event page in the browser; the API cannot propose).
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import "../../compose/glyphs.js" as G

PanePopover {
    id: popover

    property var bar: null

    name: "rsvpMenu"
    align: "right"

    PickMenu {
        rows: popover.bar ? [
            {
                "text": popover.bar.sentNote !== "" ? "Edit note" : "Add note",
                "glyph": G.text,
                "action": () => popover.bar.openNote()
            },
            {
                "text": "Propose another time",
                "glyph": G.calClock,
                "hint": "browser",
                "action": () => CalendarStore.openInBrowser(popover.bar.event.id)
            }
        ] : []
        onDone: popover.close()
    }
}
