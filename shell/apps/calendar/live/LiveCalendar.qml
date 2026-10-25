pragma Singleton

// The live meeting activity (calendar-final SPEC 6): fills Calendar.meeting from the helper's live meeting and sends it the island's actions.
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.services.calendar
import qs.services.system
import "../core/dates.js" as Dates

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
        if (!m)
            return "";
        const ids = list => (list || []).map(e => e.id).join(",");
        return [CalendarStore.revision, m.event.id, m.phase, m.joinedAt, m.endedAt, m.switchTo ? m.switchTo.event.id : "", ids(m.options)].join("|");
    }

    function eventOf(key) {
        return key ? CalendarStore.byKey(key) ?? held[key] ?? null : null;
    }

    function meetingOf(w) {
        const e = w ? eventOf(w.event) : null;
        if (!e)
            return null;
        const options = w.options ? w.options.map(eventOf) : null;
        const to = w.switchTo ? eventOf(w.switchTo.event) : null;
        held = {
            [w.event]: e
        };
        return {
            event: e,
            phase: w.phase,
            options: options && options.every(x => x) ? options : null,
            joinedAt: w.joinedAt,
            endedAt: w.endedAt,
            switchTo: to ? {
                event: to,
                at: w.switchTo.at
            } : null
        };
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
        CalendarStore.saved("I'll remind you at " + Dates.hm(fold(id, minutes)));
    }

    function decline(id, note) {
        const e = event(id);
        CalendarStore.liveOp("decline", {
            event: id
        });
        CalendarStore.rsvp(id, "declined", note || "", "", null, e ? "Reply sent: No (" + e.accountLabel + ")" + (note ? " · \"" + note + "\"" : "") : "");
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
        const org = e.organizer;
        const who = org && !org.self ? Dates.first(org.name) : "the organizer";
        CalendarStore.rsvp(id, e.response, "Running " + minutes + " min late", "", null, "Told " + who + ": running " + minutes + " min late");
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
        if (!m || !m.options)
            return;
        const [a, b] = m.options;
        CalendarStore.liveOp("choose", {
            a: a.id,
            b: b.id,
            pick: id
        });
        if (id === "both")
            CalendarStore.saved("Switch set: " + Dates.nick(b.title) + " at " + Dates.hm(b.start));
        else if (id !== "later")
            resolveOne(id === b.id ? b : a, id === b.id ? a : b, note);
    }

    function resolveOne(keep, drop, note) {
        if (keep.invite)
            CalendarStore.rsvp(keep.id, "accepted", "", "", null, false);
        const text = keep.start <= drop.start ? "Reply sent: No to " + Dates.nick(drop.title) + " (" + drop.accountLabel + ")" : "Staying in " + Dates.nick(keep.title) + " · No to " + Dates.nick(drop.title);
        CalendarStore.rsvp(drop.id, "declined", note || "", "", null, text);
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
