pragma Singleton

// Night light: on or off by hand or on a schedule (sunset to sunrise from Weather's place, or custom times), its warmth, and the screen easing to it through hyprsunset.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.state
import qs.services.system
import "schedule.js" as Schedule

// HANDOFF "Slice 5". Manual stays as set. A schedule decides by itself,
// and a toggle against it holds until its next change (forced on in the
// afternoon: on through the night; forced off at night: off until
// sunrise). The schedule's changes ease over 30 min from the moment they
// happen; a toggle eases in 2 s; warmth applies at once (reduced motion:
// everything at once). One deadline timer wakes it at the next change,
// never a tick; since a timer stops counting through a suspend, a resume
// (IslaSystem.resumed, logind) and the shared minute clock check whether
// the deadline passed meanwhile.
// Sunset and sunrise are computed here (sun.js), never fetched.
Singleton {
    id: root

    readonly property int coolest: 6500
    readonly property int warmest: 3200
    readonly property string schedule: saved.schedule
    readonly property int warmth: saved.warmth
    readonly property string from: saved.from
    readonly property string to: saved.to
    // The sunset schedule needs a place (Weather's, configured or by IP).
    readonly property bool hasPlace: !isNaN(Weather.latitude) && !isNaN(Weather.longitude)
    readonly property string place: Weather.place
    // hyprsunset did not start, or quit while the screen was warm.
    readonly property bool failed: backend.failed
    // Why: "another" (a night light Isla did not start), "missing", "quit".
    readonly property string failure: backend.reason
    // The temperature on screen now (6500: neutral).
    readonly property int kelvin: backend.kelvin

    property bool active: false
    // When the current on stretch ends (0: only when turned off), and
    // when the schedule next turns it on (0: never by itself).
    property real until: 0
    property real nextOn: 0
    // The night the sunset schedule shows: [sunset, sunrise], or null.
    property var night: null

    readonly property string untilText: Qt.formatTime(new Date(until), "HH:mm")
    readonly property string nextText: Qt.formatTime(new Date(nextOn), "HH:mm")
    // The Display page's line and the tile's.
    readonly property string stateLine: active ? (until > 0 ? "On until " + untilText : "On") : nextOn <= 0 ? "Off" : schedule === "sun" ? "Turns on at sunset, " + nextText : "Turns on at " + nextText
    readonly property string tileState: active ? (until > 0 ? "Until " + untilText : "On") : nextOn <= 0 ? "Off" : schedule === "sun" ? "At sunset" : "At " + nextText

    // Private: the next change, ms since the epoch (0: none).
    property real deadline: 0

    function start() {
        evaluate(-1);
    }

    function toggle() {
        setOn(!active);
    }

    function setOn(on) {
        if (schedule === "manual") {
            saved.manualOn = on;
        } else {
            const p = plan(Clock.ms());
            saved.forced = p.on === on ? "" : on ? "on" : "off";
            saved.forcedUntil = p.on === on || !p.span ? 0 : p.on ? p.span[1] : p.span[0];
        }
        saved.save();
        evaluate(2000);
    }

    function setWarmth(k) {
        saved.warmth = Math.max(warmest, Math.min(coolest, Math.round(k / 100) * 100));
        if (active)
            backend.go(saved.warmth, 0);
        saved.save();
    }

    // Switching schedules keeps what is on screen until the new one
    // decides: Manual starts as it was.
    function setSchedule(s) {
        if (s === schedule)
            return;
        if (s === "manual")
            saved.manualOn = active;
        saved.schedule = s;
        saved.forced = "";
        saved.save();
        evaluate(2000);
    }

    // `which` is "from" or "to"; `hm` a valid "HH:mm".
    function setTime(which, hm) {
        if (Schedule.minutes(hm) === null)
            return;
        saved[which] = Schedule.hm(Schedule.minutes(hm));
        saved.forced = "";
        saved.save();
        evaluate(2000);
    }

    // "21:00" moved by `mins` minutes around the clock ("21:15"); "" when
    // `hm` is not a time of day.
    function shifted(hm, mins) {
        const m = Schedule.minutes(hm);
        return m === null ? "" : Schedule.hm(m + mins);
    }

    function placeMoved() {
        if (schedule === "sun")
            evaluate(-1);
    }

    function plan(now) {
        return Schedule.plan(now, {
            schedule: schedule,
            place: { latitude: Weather.latitude, longitude: Weather.longitude },
            from: from,
            to: to
        });
    }

    // Recomputes the state and the deadline, and eases the screen to it:
    // over `ms`, or (-1) over what is left of the 30 min since the
    // schedule's last change (2 s when that is past).
    function evaluate(ms) {
        const now = Clock.ms();
        if (saved.forced !== "" && saved.forcedUntil > 0 && now >= saved.forcedUntil) {
            saved.forced = "";
            saved.save();
        }
        const p = schedule === "manual" ? null : plan(now);
        if (p)
            bound(p);
        active = !p ? saved.manualOn : saved.forced !== "" ? saved.forced === "on" : p.on;
        describe(p);
        arm(p, now);
        const left = p && p.changed && ms < 0 ? p.changed.at + 1800000 - now : 0;
        backend.go(active ? warmth : coolest, IslaState.reducedMotion ? 0 : ms >= 0 ? ms : Math.max(left, 2000));
    }

    // A toggle made while the schedule had no span (no place yet, a polar
    // day or night) was forced with no end: once the plan has a span it
    // ends at the plan's next change, or drops if the plan agrees.
    function bound(p) {
        if (saved.forced === "" || saved.forcedUntil > 0 || !p.span)
            return;
        if (p.on === (saved.forced === "on"))
            saved.forced = "";
        else
            saved.forcedUntil = p.on ? p.span[1] : p.span[0];
        saved.save();
    }

    // `until`, `nextOn` and `night` for the plan `p` (null: Manual). A
    // forced state reads the plan from where it ends.
    function describe(p) {
        until = 0;
        nextOn = 0;
        night = schedule === "sun" && p && p.span ? p.span : null;
        if (!p)
            return;
        const after = saved.forced !== "" && saved.forcedUntil > 0 ? plan(saved.forcedUntil) : p;
        if (!after.span)
            return;
        // A polar night's span runs to the end of the days planned: no
        // "until" then, just "On".
        if (active)
            until = after.on ? (after.span[1] - Clock.ms() < 86400000 ? after.span[1] : 0) : saved.forcedUntil;
        else
            nextOn = after.on ? saved.forcedUntil : after.span[0];
    }

    // The deadline: the forced state's end or the plan's next change; a
    // schedule with no change in sight (a polar day or night, no place)
    // looks again at the next midnight.
    function arm(p, now) {
        const marks = [saved.forced !== "" ? saved.forcedUntil : 0, p && p.span ? (p.on ? p.span[1] : p.span[0]) : 0].filter(t => t > now);
        if (p && marks.length === 0) {
            const d = new Date(now);
            d.setHours(24, 0, 0, 0);
            marks.push(d.getTime());
        }
        deadline = marks.length > 0 ? Math.min(...marks) : 0;
        wake.interval = Math.max(1, Math.min(2147483000, deadline - now));
        wake.running = deadline > 0;
    }

    Hyprsunset {
        id: backend
    }

    NightSettings {
        id: saved

        dir: IslaState.stateDir
        onReady: root.evaluate(-1)
    }

    Timer {
        id: wake

        onTriggered: root.evaluate(-1)
    }

    Connections {
        target: Clock

        function onMinuteChanged() {
            if (root.deadline > 0 && Clock.ms() >= root.deadline)
                root.evaluate(-1);
        }
        function onOffsetChanged() {
            root.evaluate(-1);
        }
    }

    Connections {
        target: IslaSystem

        function onResumed() {
            if (root.deadline > 0 && Clock.ms() >= root.deadline)
                root.evaluate(-1);
        }
    }

    Connections {
        target: Weather

        // Weather sets the latitude, then the longitude: a half-set place
        // plans nothing (schedule.js), the second change plans for real.
        function onLatitudeChanged() {
            root.placeMoved();
        }
        function onLongitudeChanged() {
            root.placeMoved();
        }
    }
}
