pragma Singleton

// Calendar provider for the island: agenda, next event and the live meeting; empty until a calendar implementation fills it.
import QtQuick
import Quickshell

// The island's only door to calendar data. The Calendário glance (row,
// bubble mini, Agenda card, quick actions) and the meeting live glance
// (calendar-final SPEC 5.1.1 and 6) read it; nothing here fetches anything.
// docs/calendar-provider.md is the full contract.
//
// A calendar implementation fills it: it sets `backend` to an object with
// the action functions below (join, snooze, decline, choose, openApp,
// openEvent) and keeps `today`, `tomorrow` and `meeting` current, then sets
// `ready`. While `ready` is false (the default) both glances are hidden.
//
// Event shape (today, tomorrow, meeting.event, meeting.options):
//   { id, title, start: Date, end: Date, allDay: bool, calendar: name,
//     color, location, meetUrl, meetCode, account (the address it opens
//     with), organizer: { name, avatar }, attendees: [{ name, avatar,
//     response: "accepted" | "declined" | "tentative" | "needsAction",
//     self: bool }], response (own RSVP, same values) }
//
// Live meeting (the calendar owns the phases, the island the mechanics):
//   { event, phase, options, joinedAt, endedAt } where phase is
//   "arrive" (T-10), "count", "wait" (from T-2), "start" (T0), "late"
//   (from T+3), "call" (after Entrar; joinedAt in ms), "ended" (4 s;
//   endedAt in ms) or "conflict" (two at once: options holds both).
Singleton {
    id: root

    property bool ready: false
    property var today: []
    property var tomorrow: []
    property var meeting: null
    property QtObject backend: null

    // The first event of today, then tomorrow, that has not ended, or null.
    readonly property var next: {
        const now = Date.now();
        for (const e of today.concat(tomorrow))
            if (!e.allDay && e.end.getTime() > now)
                return e;
        return null;
    }

    // Joins the event's call (opens its Meet link with its account).
    function join(id) {
        call("join", id);
    }

    // Snoozes the reminder for `minutes`.
    function snooze(id, minutes) {
        call("snooze", id, minutes);
    }

    // Declines the event (Não vou).
    function decline(id) {
        call("decline", id);
    }

    // Conflict: keep `id` (or "both", or "later" to decide later).
    function choose(id) {
        call("choose", id);
    }

    function openApp() {
        call("openApp");
    }

    function openEvent(id) {
        call("openEvent", id);
    }

    function call(name, ...args) {
        if (backend && typeof backend[name] === "function")
            backend[name](...args);
    }
}
