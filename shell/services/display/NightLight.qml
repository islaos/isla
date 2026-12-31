pragma Singleton

// Night light: on or off by hand or on a schedule (sunset to sunrise from Weather's place, or custom times), its warmth, and the screen easing to it through hyprsunset.
import QtQuick
import Quickshell
import qs.services.state
import qs.services.display.night
import qs.services.system
import "schedule.js" as Schedule
import "night/night-plan.js" as Plan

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

    readonly property string untilText: Qt.formatTime(new Date(until), "HH:mm") // i18n: not text
    readonly property string nextText: Qt.formatTime(new Date(nextOn), "HH:mm") // i18n: not text
    // The Display page's line and the tile's (translated; IPC: status-line.js).
    readonly property string stateLine: active ? (until > 0 ? qsTrId("display.nightLight.onUntil").arg(untilText) : qsTrId("display.nightLight.on")) : nextOn <= 0 ? qsTrId("display.nightLight.off") : schedule === "sun" ? qsTrId("display.nightLight.turnsOnAtSunset").arg(nextText) : qsTrId("display.nightLight.turnsOnAt").arg(nextText)
    readonly property string tileState: active ? (until > 0 ? qsTrId("display.nightLight.until").arg(untilText) : qsTrId("display.nightLight.on")) : nextOn <= 0 ? qsTrId("display.nightLight.off") : schedule === "sun" ? qsTrId("display.nightLight.atSunset") : qsTrId("display.nightLight.at").arg(nextText)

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
            Plan.force(saved, plan(Clock.ms()), on);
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
            place: {
                latitude: Weather.latitude,
                longitude: Weather.longitude
            },
            from: from,
            to: to
        });
    }

    // Recomputes the state and the deadline, and eases the screen to it:
    // over `ms`, or (-1) over what is left of the 30 min since the
    // schedule's last change (2 s when that is past).
    function arm(p, now) {
        deadline = Plan.deadline(p, saved, now);
        watch.arm(deadline - now);
    }

    function evaluate(ms) {
        const now = Clock.ms();
        if (saved.forced !== "" && saved.forcedUntil > 0 && now >= saved.forcedUntil) {
            saved.forced = "";
            saved.save();
        }
        const p = schedule === "manual" ? null : plan(now);
        if (p && Plan.bound(saved, p))
            saved.save();
        active = Plan.isOn(p, saved);
        const d = Plan.describe(p, schedule, active, saved, now, plan);
        until = d.until;
        nextOn = d.nextOn;
        night = d.night;
        arm(p, now);
        const left = p && p.changed && ms < 0 ? p.changed.at + 1800000 - now : 0;
        backend.go(active ? warmth : coolest, IslaState.reducedMotion ? 0 : ms >= 0 ? ms : Math.max(left, 2000));
    }

    Hyprsunset {
        id: backend
    }

    NightSettings {
        id: saved

        dir: IslaState.stateDir
        onReady: root.evaluate(-1)
    }

    NightWatch {
        id: watch

        session: root
    }
}
