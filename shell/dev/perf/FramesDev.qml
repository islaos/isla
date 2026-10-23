// Dev IPC (target isladevframes): when a monitor's island window swaps its frames, for frame rate measurements (tools/perf/frame-rate.sh).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.island

// `qs ipc call isladevframes start DP-2` starts recording the time of
// every frame DP-2's island swaps; `stop` stops and answers the gaps
// between consecutive frames in ms, space separated ("" when fewer than
// two). The swap arrives on the GUI thread, so a busy GUI thread shows as
// late frames, which is the point. One push per frame, only between start
// and stop.
Scope {
    id: root

    // At 240 Hz this is a minute.
    readonly property int maxFrames: 14400

    property QtObject window: null
    property var times: []

    Connections {
        target: root.window
        enabled: root.window !== null

        function onFrameSwapped() {
            if (root.times.length < root.maxFrames)
                root.times.push(Date.now());
        }
    }

    IpcHandler {
        target: "isladevframes"

        function start(screen: string): string {
            const deck = Decks.deck(screen);
            if (!deck || !deck.pos.window)
                return "no deck";
            root.times = [];
            root.window = deck.pos.window;
            return "ok";
        }

        function stop(): string {
            const t = root.times;
            root.window = null;
            root.times = [];
            const gaps = [];
            for (let i = 1; i < t.length; i++)
                gaps.push(t[i] - t[i - 1]);
            return gaps.join(" ");
        }
    }
}
