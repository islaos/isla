pragma Singleton

// The island's one timer, stopwatch and alarm list, shared by every monitor so their numbers never diverge.
import QtQuick
import Quickshell

// One object for all islands (gestures SPEC 7): the Timer glance, its
// bubble, the timer done temporary glance and the ear all read it.
//   state      idle | running | paused | done (the alarm rings)
//   mode       timer | stopwatch | alarm: what rang or runs last
//   remaining  ms left (whole seconds shown rounded up), duration the total
//   doneAt     Date it rang, for "5:00 terminado às 13:47"
// The stopwatch (swElapsed, swRunning) and the alarms (in memory, empty by
// default: { time "07:00", days "Dias úteis", weekdays [1..5], on }) are
// independent of the timer; an alarm that fires rings like a timer
// (state done, mode alarm). finished() fires once per ring.
Singleton {
    id: root

    property string state: "idle"
    property string mode: "timer"
    property string label: "Timer"
    property real duration: 5 * 60 * 1000
    property real remaining: duration
    property var doneAt: null
    property real swElapsed: 0
    property bool swRunning: false
    property var alarms: []

    readonly property bool active: state === "running" || state === "done"

    // Wall clock ends, so a busy event loop never slows the count.
    property real _endsAt: 0
    property real _swSince: 0
    property real _swBase: 0
    property string _lastAlarm: ""

    signal finished

    // Starts a countdown of `ms`; `label` keeps the last one when omitted.
    function start(ms, label) {
        if (label !== undefined && label !== "")
            root.label = label;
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

    // Zerar: back to idle with the last duration.
    function reset() {
        state = "idle";
        mode = "timer";
        remaining = duration;
    }

    // Parar o alarme.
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
        if (swRunning) {
            _swBase = swElapsed;
            swRunning = false;
        } else {
            _swSince = Date.now();
            swRunning = true;
        }
    }

    function swReset() {
        swRunning = false;
        swElapsed = 0;
        _swBase = 0;
    }

    function setAlarm(index, on) {
        const next = alarms.slice();
        if (index < 0 || index >= next.length)
            return;
        next[index] = Object.assign({}, next[index], { on: on });
        alarms = next;
    }

    // An enabled alarm whose time is now (once per minute) rings.
    function checkAlarms() {
        const now = new Date();
        const hm = Qt.formatTime(now, "hh:mm");
        const key = Qt.formatDate(now, "yyyy-MM-dd") + " " + hm;
        if (key === _lastAlarm)
            return;
        for (const a of alarms) {
            if (!a.on || a.time !== hm || (a.weekdays && a.weekdays.indexOf(now.getDay()) < 0))
                continue;
            _lastAlarm = key;
            label = "Alarme";
            duration = 60000;
            ring("alarm");
            return;
        }
    }

    Timer {
        interval: 200
        repeat: true
        running: root.state === "running"
        onTriggered: root.tick()
    }

    Timer {
        interval: 200
        repeat: true
        running: root.swRunning
        onTriggered: root.swElapsed = root._swBase + Date.now() - root._swSince
    }

    Timer {
        interval: 15000
        repeat: true
        running: root.alarms.some(a => a.on)
        onTriggered: root.checkAlarms()
    }
}
