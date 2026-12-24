pragma Singleton

// Calendar provider for the island: agenda, next event, sync status and the live meeting; empty until a calendar implementation fills it.
import QtQuick
import Quickshell
import qs.services.state
import qs.services.system

// The island's only door to calendar data. The Calendar glance (row,
// bubble mini, Agenda card, quick actions) and the meeting live glance
// (calendar-final SPEC 5.1, 5.2 and 6) read it; nothing here fetches
// anything. docs/calendar-provider.md is the full contract, event and
// meeting shapes included.
//
// A calendar implementation (shell/apps/calendar) fills it: it sets
// `backend` to an object with the action functions below and keeps
// `today`, `tomorrow`, `meeting`, `status`, `notice` and `multiAccount`
// current, then sets `ready`. While `ready` is false (the default) both
// glances are hidden.
Singleton {
    id: root

    // The keys the quick actions name, as configured ("" for none).
    readonly property string joinKeys: IslaState.keyText("meeting")
    readonly property string openKeys: IslaState.keyText("calendar")

    property bool ready: false
    // Today's and tomorrow's events (all day first, then by start).
    property var today: []
    property var tomorrow: []
    // The meeting the island escalates now, or null.
    property var meeting: null
    // "ok", "loading" (first sync), "offline" (cached data) or
    // "signedOut" (no connected account: the card is the connect card).
    property string status: "ok"
    // The account problem the card's status strip and the glance's alert
    // mark show, or null: { kind: "offline" | "reauth" | "blocked" | "ics",
    // account (label), accountId, at (Date of the data, offline) }.
    property var notice: null
    // Two or more connected accounts: rows draw the account mark.
    property bool multiAccount: false
    property QtObject backend: null

    // The first event of today, then tomorrow, that has not ended, is
    // not all day or long and is not declined, or null. Re-read each minute.
    readonly property var next: {
        const now = Clock.now.getTime() > 0 ? Clock.ms() : 0;
        for (const e of today.concat(tomorrow))
            if (!e.allDay && !e.long && e.end.getTime() > now && e.response !== "declined")
                return e;
        return null;
    }

    // Joins the event's call (opens its Meet link with its account).
    function join(id) {
        call("join", id);
    }

    // Snoozes the reminder or the live activity for `minutes`.
    function snooze(id, minutes) {
        call("snooze", id, minutes);
    }

    // Declines the event (Decline), with an optional note.
    function decline(id, note) {
        call("decline", id, note);
    }

    // Dismiss: the island stops showing the meeting; no reply is sent.
    function dismiss(id) {
        call("dismiss", id);
    }

    // Conflict: keep `id` (or "both", or "later" to decide later); `note`
    // goes with the answer to the meeting left out.
    function choose(id, note) {
        call("choose", id, note);
    }

    // "5 min late": the note only, and the activity folds for 5 min.
    function late(id, minutes) {
        call("late", id, minutes);
    }

    // "Left the call": the call ends now.
    function leave(id) {
        call("leave", id);
    }

    // "Switch to <next>": leaves the call and joins `id`.
    function switchTo(id) {
        call("switchTo", id);
    }

    // Answers an invite: "accepted", "tentative" or "declined".
    function rsvp(id, response) {
        call("rsvp", id, response);
    }

    function copyLink(id) {
        call("copyLink", id);
    }

    function openMaps(id) {
        call("openMaps", id);
    }

    function openInBrowser(id) {
        call("openInBrowser", id);
    }

    function openApp() {
        call("openApp");
    }

    function openEvent(id) {
        call("openEvent", id);
    }

    // The app's new event form (Novo evento).
    function newEvent() {
        call("newEvent");
    }

    // The status strip's action: "retry" (offline), "reauth", "options"
    // (blocked), or "connect" (signed out).
    function resolve(action) {
        call("resolve", action);
    }

    function call(name, ...args) {
        if (backend && typeof backend[name] === "function")
            backend[name](...args);
    }
}
