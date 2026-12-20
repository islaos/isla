// Capture's two timers: the countdown's second tick that fires the pending action, and the short wait before the color picker starts.
import QtQuick
import Quickshell
import qs.services.tools

Scope {
    id: root

    required property var session

    function startCountdown() {
        tick.restart();
    }

    function startPick() {
        later.start();
    }

    function stopAll() {
        tick.stop();
        later.stop();
    }

    Timer {
        id: tick

        interval: 1000
        repeat: true
        onTriggered: {
            const s = root.session;
            s.left -= 1;
            if (s.left > 0)
                return;
            stop();
            s.phase = "";
            const action = s.pending;
            s.pending = null;
            if (action)
                action();
        }
    }

    Timer {
        id: later

        interval: 150
        onTriggered: ScreenColor.pick()
    }
}
