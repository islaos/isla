// The stopwatch behind TimerService (swElapsed, swRunning): independent of the countdown, measured against the wall clock so a busy event loop never slows it.
import QtQuick

QtObject {
    id: root

    property real elapsed: 0
    property bool running: false

    property real _since: 0
    property real _base: 0

    function toggle() {
        if (running) {
            _base = elapsed;
            running = false;
        } else {
            _since = Date.now();
            running = true;
        }
    }

    function reset() {
        running = false;
        elapsed = 0;
        _base = 0;
    }

    property Timer ticker: Timer {
        interval: 200
        repeat: true
        running: root.running
        onTriggered: root.elapsed = root._base + Date.now() - root._since
    }
}
