pragma Singleton

// Keep awake: no idle lock and no monitors off for 30 min, 1 h, 2 h or until turned off; the islands' IdleInhibitor follows `on`, and a wall-clock deadline turns it off.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.core
import qs.services.state
import qs.services.system

// HANDOFF "Slice 4". An IdleInhibitor enabled by `on` sits on the first
// island's window (shell.qml), so it outlives the Control center.
// `minutes` is the duration chosen last (0: until turned off), kept across
// restarts; Keep awake itself is off after a restart. `until` is wall
// time (Clock.ms(), the dev clock included): QML timers run on the
// monotonic clock, which stops while the machine sleeps, so the Timer
// aimed at the deadline runs late after a suspend. isla-system's
// `resumed` (logind's PrepareForSleep(false)) checks the deadline at once
// on wake, and every turn of the shared minute clock checks it as well.
// A view that shows the time left ticks itself (AwakeLeft) while shown.
Singleton {
    id: root

    property bool on: false
    // When it ends, in ms since the epoch; 0 while it has no end.
    property real until: 0
    readonly property int minutes: IslaState.keepAwakeFor
    readonly property var choices: [30, 60, 120, 0]

    function enable() {
        until = minutes > 0 ? Clock.ms() + minutes * 60000 : 0;
        on = true;
        arm();
    }

    function disable() {
        on = false;
        until = 0;
        end.stop();
    }

    // Aims the timer at the deadline once, as a monotonic timer does: it
    // does not follow the wall clock afterwards (a resume, the dev hook's
    // rewind), which is what `resumed` and the minute clock are for.
    function arm() {
        if (on && until > 0) {
            end.interval = Math.max(1, until - Clock.ms());
            end.restart();
        } else {
            end.stop();
        }
    }

    function toggle() {
        if (on)
            disable();
        else
            enable();
    }

    // A new duration; while on it counts from now.
    function choose(m) {
        if (!choices.includes(m))
            return;
        IslaState.setIslandPref("keepAwakeFor", m);
        if (on)
            enable();
    }

    // Off once the wall clock passed the deadline.
    function check() {
        if (on && until > 0 && Clock.ms() >= until)
            disable();
    }

    Connections {
        target: Clock

        function onMinuteChanged() {
            root.check();
        }
    }

    Connections {
        target: IslaSystem

        function onResumed() {
            root.check();
        }
    }

    // A coarse timer may fire a little early: it aims again at what is left.
    Timer {
        id: end

        onTriggered: {
            root.check();
            root.arm();
        }
    }

    // With Apps can keep the screen awake off, isla-idle ignores Wayland's
    // inhibitors, this island's included: Keep awake then also
    // holds a systemd idle inhibitor, which isla-idle still honours. It dies
    // with the island: setpriv's parent death signal, on both processes.
    Process {
        running: root.on && !!Quickshell.env("ISLA_LOCKER") && !IdleSettings.appsKeepAwake // i18n: not text
        command: ["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=idle", "--who=Isla", "--why=Keep awake", "--mode=block", "setpriv", "--pdeathsig", "TERM", "sleep", "infinity"] // i18n: not text
    }
}
