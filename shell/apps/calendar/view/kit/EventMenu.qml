// The right click menu of an event: open, join and copy the call, answer as checked rows, edit, duplicate, move to another calendar (a drill-down), delete last and in danger.
import QtQuick
import qs.apps.calendar
import qs.apps.calendar.compose.kit
import "../../compose/glyphs.js" as G
import "../../compose/draft/draft-out.js" as DraftOut

PickMenu {
    id: menu

    required property var view
    readonly property var event: view.menuEvent
    readonly property bool call: !!event && !!event.meetUrl && !event.allDay
    readonly property bool answers: !!event && !event.readOnly && event.attendees.some(a => a.self)
    readonly property bool editable: !!event && !event.readOnly
    // The "Move to" list (only the organizer can move) replaces the rows while it is open.
    property bool moving: false
    readonly property var targets: !event || (event.organizer && !event.organizer.self) ? [] : CalendarStore.calendars.filter(c => c.accountId === event.accountId && c.writable)

    function answer(response) {
        const id = event.id;
        CalendarStore.rsvp(id, response, "", event.accountId, ok => {
            if (ok)
                view.select(id);
        });
    }
    function row(text, response) {
        return {
            "text": text,
            "checked": event.response === response,
            "action": () => answer(response)
        };
    }

    function moveTo(calendarId) {
        CalendarStore.move(event.id, calendarId, (ok, r) => ok || view.toast(qsTr("Could not move: %1").arg((r && r.message) || qsTr("try again"))));
    }
    readonly property var moveRows: [
        {
            "text": qsTr("Back"),
            "glyph": G.chevronLeft,
            "keep": true,
            "action": () => menu.moving = false
        },
        {
            "separator": true
        }
    ].concat(targets.map(c => ({
                "text": c.name,
                "dot": c.color,
                "checked": c.id === event.calendarId,
                "action": () => c.id === event.calendarId || moveTo(c.id)
            })))

    rows: !event ? [] : moving ? moveRows : [
        {
            "title": event.title
        },
        {
            "text": qsTr("Open"),
            "glyph": G.openNew,
            // i18n: not text
            "hint": "Enter",
            "action": () => view.select(event.id)
        },
        call ? {
            "text": qsTr("Join video call"),
            "glyph": G.video,
            "hint": "J",
            "action": () => CalendarStore.join(event.id)
        } : null, call ? {
            "text": qsTr("Copy call link"),
            "glyph": G.copy,
            "action": () => CalendarStore.copyLink(event.id)
        } : null, answers ? {
            "separator": true
        } : null, answers ? row(qsTr("Going"), "accepted") : null, answers ? row(qsTr("Maybe"), "tentative") : null, answers ? row(qsTr("Not going"), "declined") : null,
        {
            "separator": true
        },
        editable ? {
            "text": qsTr("Edit"),
            "glyph": G.pencil,
            "hint": "E",
            "action": () => {
                view.select(event.id);
                view.edit();
            }
        } : null, editable ? {
            "text": qsTr("Duplicate"),
            "glyph": G.copy,
            // i18n: not text
            "hint": "Ctrl D",
            "action": () => view.compose("form", DraftOut.duplicate(event))
        } : null, editable && targets.length > 1 ? {
            "text": qsTr("Move to calendar"),
            "glyph": G.calBlank,
            "more": true,
            "keep": true,
            "action": () => menu.moving = true
        } : null, editable ? {
            "text": qsTr("Delete"),
            "glyph": G.trash,
            // i18n: not text
            "hint": "Del",
            "danger": true,
            "action": () => {
                view.select(event.id);
                view.remove();
            }
        } : null].filter(Boolean)
    onDone: view.closePopover()
}
