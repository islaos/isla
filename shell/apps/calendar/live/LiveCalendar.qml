pragma Singleton

// The live meeting activity (calendar-final SPEC 6): computes Calendar.meeting from the store and the island's clock, and its actions.
import QtQuick
import Quickshell
import qs.apps.calendar
import qs.services.calendar
import qs.services.state
import qs.services.system
import "machine.js" as Machine
import "../core/dates.js" as Dates

// Phases come from machine.js; this keeps the activity's state (`act`:
// joined, left or dismissed, folded, declined, resolved choices, the
// "both" plan) and re-runs the machine when the data, the clock offset
// (the dev clock) or Do Not Disturb change, at the next computed boundary
// (one Timer), and every second while a meeting is live. Time is
// Clock.ms() only.
Singleton {
    id: root

    property var act: Machine.fresh()
    property string lastKey: ""

    // Creates the singleton (shell.qml) so it fills Calendar from then on.
    function start() {
        evaluate();
    }

    function keyOf(m) {
        if (!m)
            return "";
        const ids = list => (list || []).map(e => e.id).join(",");
        return [CalendarStore.revision, m.event.id, m.phase, m.joinedAt, m.endedAt, m.switchTo ? m.switchTo.event.id : "", ids(m.options)].join("|");
    }

    function evaluate() {
        const now = Clock.ms();
        const m = Machine.want(CalendarStore.events, act, now, IslaState.dnd);
        const key = keyOf(m);
        if (key !== lastKey) {
            lastKey = key;
            Calendar.meeting = m;
        }
        const next = Machine.nextBoundary(CalendarStore.events, act, now);
        boundary.interval = Math.max(1, Math.min(next ? next - now : 3600000, 3600000));
        boundary.restart();
        tick.running = m !== null;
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
        const next = Machine.candidates(CalendarStore.events, act, Clock.ms())[0];
        if (next)
            join(next.id);
    }

    function snooze(id, minutes) {
        const until = Clock.ms() + minutes * 60000;
        act.collapsed = {
            id: id,
            until: until
        };
        CalendarStore.saved("I'll remind you at " + Dates.hm(until));
        evaluate();
    }

    function decline(id, note) {
        const e = event(id);
        act.declined[id] = true;
        CalendarStore.rsvp(id, "declined", note || "", "", null, e ? "Reply sent: No (" + e.accountLabel + ")" + (note ? " · \"" + note + "\"" : "") : "");
        evaluate();
    }

    // Dismiss: the island stops showing this meeting; no reply is sent.
    function dismiss(id) {
        act.done[id] = true;
        if (act.collapsed && act.collapsed.id === id)
            act.collapsed = null;
        evaluate();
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
        act.collapsed = {
            id: id,
            until: Clock.ms() + minutes * 60000
        };
        evaluate();
    }

    function leave(id) {
        if (!act.joined)
            return;
        act.done[act.joined] = true;
        act.ended = {
            event: event(act.joined),
            at: Clock.ms()
        };
        act.joined = "";
        evaluate();
    }

    // Trocar: the call ends without the ended note and `id` is joined.
    function switchTo(id) {
        if (act.joined)
            act.done[act.joined] = true;
        act.joined = "";
        act.ended = null;
        join(id);
    }

    // The overlap choice: an event id (stay there, the other is declined
    // with `note`), "both" (the switch plan) or "later" (back to count).
    function choose(id, note) {
        const m = Calendar.meeting;
        if (!m || !m.options)
            return;
        const [a, b] = m.options;
        if (id === "later") {
            act.later[a.id] = true;
            return evaluate();
        }
        act.resolved[a.id] = true;
        act.resolved[b.id] = true;
        if (act.arrived && act.arrived.id === a.id)
            act.arrived.fresh = false;
        if (id === "both") {
            act.plan = {
                from: a.id,
                to: b.id
            };
            CalendarStore.saved("Switch set: " + Machine.nick(b.title) + " at " + Dates.hm(b.start));
        } else {
            resolveOne(id === b.id ? b : a, id === b.id ? a : b, note);
        }
        evaluate();
    }

    function resolveOne(keep, drop, note) {
        if (keep.invite)
            CalendarStore.rsvp(keep.id, "accepted", "", "", null, false);
        act.declined[drop.id] = true;
        const text = keep.start <= drop.start ? "Reply sent: No to " + Machine.nick(drop.title) + " (" + drop.accountLabel + ")" : "Staying in " + Machine.nick(keep.title) + " · No to " + Machine.nick(drop.title);
        CalendarStore.rsvp(drop.id, "declined", note || "", "", null, text);
    }

    function reset() {
        act = Machine.fresh();
        lastKey = "";
        Calendar.meeting = null;
        evaluate();
    }

    Connections {
        target: CalendarStore

        function onRevisionChanged() {
            Qt.callLater(root.evaluate);
        }
        function onJoined(eventId) {
            Object.assign(root.act, {
                joined: eventId,
                joinedAt: Clock.ms(),
                ended: null,
                collapsed: null
            });
            root.evaluate();
        }
        function onResetting() {
            root.reset();
        }
    }

    Connections {
        target: Clock

        function onOffsetChanged() {
            root.evaluate();
        }
    }

    Connections {
        target: IslaState

        function onDndChanged() {
            root.evaluate();
        }
    }

    Timer {
        id: boundary

        onTriggered: root.evaluate()
    }

    Timer {
        id: tick

        interval: 1000
        repeat: true
        onTriggered: root.evaluate()
    }

    IslandBridge {
        live: root
    }
}
