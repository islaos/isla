// Dev IPC (target isladevstall): the GUI thread's stalls while recording, from a 1 ms timer's late ticks (tools/perf/files-stall.sh).
import QtQuick
import Quickshell
import Quickshell.Io

// `qs ipc call isladevstall start` ticks a 1 ms timer on the GUI thread;
// `stop` stops it and answers the longest gap between two ticks and every
// gap over 4 ms (one frame at 240 Hz), in ms: "max 27 over 27 6". A gap
// is the time the GUI thread spent on something else, so it bounds the
// longest stall from above. Ticks only between start and stop.
Scope {
    id: root

    property real last: 0
    property real longest: 0
    property var over: []

    Timer {
        id: tick

        interval: 1
        repeat: true
        onTriggered: {
            const now = Date.now();
            const gap = now - root.last;
            root.last = now;
            if (gap > root.longest)
                root.longest = gap;
            if (gap > 4)
                root.over.push(gap);
        }
    }

    IpcHandler {
        target: "isladevstall"

        function start(): string {
            root.longest = 0;
            root.over = [];
            root.last = Date.now();
            tick.start();
            return "ok";
        }

        function stop(): string {
            tick.stop();
            return "max " + root.longest + " over " + root.over.join(" ");
        }
    }
}
