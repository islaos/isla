pragma Singleton

// The live meeting activity (calendar-final SPEC 6): fills Calendar.meeting from the helper's live meeting and sends it the island's actions.
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.services.calendar
import qs.services.system
import "../core/dates.js" as Dates
import "live-meeting.js" as Meeting
import "live-replies.js" as Replies

// The helper runs the phases and keeps the activity's state (joined, left
// or dismissed, folded, declined, resolved choices, the "both" plan),
// looking at the clock only at the next boundary (PROTOCOL.md, "View").
// This turns its `live` event's keys into the island's events, a new
// meeting object on each change or store revision, and turns the actions
// into its ops, with their replies and toasts. Time is Clock.ms() only.
Singleton {
    id: root

    property string lastKey: ""
    // Events of the meeting last shown, by key: an ended call keeps its
    // event when the event leaves the list.
    property var held: ({})

    // Creates the singleton (shell.qml) so it fills Calendar from then on.
    function start() {
        refresh();
    }

    function keyOf(m) {
        return Meeting.keyOf(CalendarStore.revision, m);
    }

    function eventOf(key) {
        return key ? CalendarStore.byKey(key) ?? held[key] ?? null : null;
    }

    function meetingOf(w) {
        const m = Meeting.meetingOf(w, eventOf);
        if (m)
            held = {
                [w.event]: m.event
            };
        return m;
    }

    function refresh() {
        const state = CalendarStore.liveState;
        const m = meetingOf(state ? state.meeting : null);
        const key = keyOf(m);
        if (key !== lastKey) {
            lastKey = key;
            Calendar.meeting = m;
        }
    }

    function event(id) {
        return CalendarStore.find(id);
    }

    function join(id) {
        CalendarStore.join(id);
    }

    // Super+Alt+J: the live meeting, the switch target in a call, or the
    // next joinable one within 10 min.
    function joinNow() {
        const m = Calendar.meeting;
        if (m && m.phase === "call")
            return m.switchTo ? switchTo(m.switchTo.event.id) : undefined;
        if (m && m.phase !== "ended")
            return join(m.event.id);
        const state = CalendarStore.liveState;
        const next = eventOf(state ? state.joinable : "");
        if (next)
            join(next.id);
    }

    function fold(id, minutes) {
        const until = Clock.ms() + minutes * 60000;
        CalendarStore.liveOp("fold", {
            event: id,
            until: until
        });
        return until;
    }

    function snooze(id, minutes) {
        CalendarStore.saved(qsTrId("calendar.liveCalendar.illRemindYouAt").arg(Dates.hm(fold(id, minutes))));
    }

    function decline(id, note) {
        Replies.decline(CalendarStore, event(id), id, note);
    }

    // Dismiss: the island stops showing this meeting; no reply is sent.
    function dismiss(id) {
        CalendarStore.liveOp("dismiss", {
            event: id
        });
    }

    // "N min late": the note to the organizer (response kept), and the
    // activity folds for N min.
    function late(id, minutes) {
        const e = event(id);
        if (!e)
            return;
        Replies.late(CalendarStore, e, id, minutes);
        fold(id, minutes);
    }

    function leave(id) {
        CalendarStore.liveOp("leave", {
            at: Clock.ms()
        });
    }

    // Switch: the call ends without the ended note and `id` is joined.
    function switchTo(id) {
        CalendarStore.liveOp("switch", {});
        join(id);
    }

    // The overlap choice: an event id (stay there, the other is declined
    // with `note`), "both" (the switch plan) or "later" (back to count).
    function choose(id, note) {
        const m = Calendar.meeting;
        if (m && m.options)
            Replies.choose(CalendarStore, m, id, note);
    }

    Connections {
        target: CalendarStore

        function onRevisionChanged() {
            root.refresh();
        }
        function onLiveStateChanged() {
            root.refresh();
        }
        function onJoined(eventId) {
            CalendarStore.liveOp("joined", {
                event: eventId,
                at: Clock.ms()
            });
        }
        // The helper starts over too (devReset restarts it).
        function onResetting() {
            root.lastKey = "";
            root.held = {};
            Calendar.meeting = null;
        }
    }

    IslandBridge {
        live: root
    }
}
