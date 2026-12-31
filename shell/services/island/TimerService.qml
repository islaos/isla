pragma Singleton

// The island's one timer, stopwatch and alarm list, shared by every monitor so their numbers never diverge.
import QtQuick
import "timer"
import Quickshell

// One object for all islands (gestures SPEC 7): the Timer glance, its
// bubble, the timer done temporary glance and the ear all read it.
//   state      idle | running | paused | done (the alarm rings)
//   mode       timer | stopwatch | alarm: what rang or runs last
//   remaining  ms left (whole seconds shown rounded up), duration the total
//   doneAt     Date it rang, for "5:00 finished at 13:47"
// The stopwatch (swElapsed, swRunning) and the alarms (in memory, empty by
// default: { time "07:00", days "Weekdays", weekdays [1..5], on }) are
// independent of the timer; an alarm that fires rings like a timer
// (state done, mode alarm). finished() fires once per ring.
Singleton {
    id: root

    property string state: "idle" // i18n: not text
    property string mode: "timer"
    // Kept as a function, so the default names follow the interface's language.
    property var naming: () => qsTrId("island.timerService.timer")
    readonly property string label: naming()
    property real duration: 5 * 60 * 1000
    property real remaining: duration
    property var doneAt: null
    readonly property real swElapsed: sw.elapsed
    readonly property bool swRunning: sw.running
    property alias alarms: al.list

    // Wall clock ends, so a busy event loop never slows the count.
    property real _endsAt: 0

    signal finished

    // Starts a countdown of `ms`; `label` keeps the last one when omitted.
    function start(ms, label) {
        if (label !== undefined && label !== "")
            root.naming = () => label;
        mode = "timer";
        duration = Math.max(1000, ms);
        remaining = duration;
        _endsAt = Date.now() + remaining;
        state = "running";
    }

    function pause() {
        if (state !== "running")
            return;
        tick();
        state = "paused";
    }

    function resume() {
        if (state !== "paused")
            return;
        _endsAt = Date.now() + remaining;
        state = "running";
    }

    function togglePause() {
        if (state === "running")
            pause();
        else
            resume();
    }

    // Running or paused: one more minute. Ringing: a fresh minute.
    function addMinute() {
        if (state === "done") {
            start(60000);
            return;
        }
        if (state !== "running" && state !== "paused")
            return;
        remaining += 60000;
        _endsAt += 60000;
        duration = Math.max(duration, remaining);
    }

    // Reset: back to idle with the last duration.
    function reset() {
        state = "idle";
        mode = "timer";
        remaining = duration;
    }

    // Stop the alarm.
    function stopAlarm() {
        if (state === "done")
            reset();
    }

    // Jumps to zero and rings (dev hooks, tests).
    function finish() {
        if (state === "running" || state === "paused")
            ring("timer");
    }

    function ring(how) {
        mode = how;
        remaining = 0;
        doneAt = new Date();
        state = "done";
        finished();
    }

    function tick() {
        if (state !== "running")
            return;
        remaining = Math.max(0, _endsAt - Date.now());
        if (remaining === 0)
            ring("timer");
    }

    function swToggle() {
        sw.toggle();
    }

    function swReset() {
        sw.reset();
    }

    function setAlarm(index, on) {
        al.set(index, on);
    }

    // An enabled alarm whose time is now (once per minute) rings.
    function checkAlarms() {
        al.check();
    }

    Timer {
        interval: 200
        repeat: true
        running: root.state === "running"
        onTriggered: root.tick()
    }

    Stopwatch {
        id: sw
    }

    AlarmList {
        id: al

        onDue: {
            root.naming = () => qsTrId("island.timerService.alarm");
            root.duration = 60000;
            root.ring("alarm");
        }
    }
}
