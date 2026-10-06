// Dev IPC (target isladevtrace): per-frame JSON lines of a monitor's deck (as isladev deckState builds them) for motion comparisons.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.island

// `qs ipc call isladevtrace start DP-2 /tmp/trace.jsonl` starts sampling
// the deck of DP-2 on every frame; `qs ipc call isladevtrace stop` writes
// the buffered lines to the path (one JSON object per line, the
// deckState fields plus `ms`, the time since start, `gesture`, true while
// a press or drag holds the deck, and `hovered`, the deck's hover that
// pauses its timers) and answers the frame count.
// `state()` answers "idle" or "tracing <screen> <frames>". Used by
// tools/gestures/trace-shell.sh. The state lives outside the handler so
// only the three functions cross IPC.
Scope {
    id: root

    // At 60 Hz this is two minutes, far past any motion worth tracing.
    readonly property int maxFrames: 7200

    property string screen: ""
    property string path: ""
    property real startedAt: 0
    property var lines: []

    // One line: the deck state with the elapsed ms and the pointer flags in front.
    function sample(): void {
        const json = snapshot.deckState(screen);
        const deck = Decks.deck(screen);
        if (json === "{}" || lines.length >= maxFrames)
            return;
        const flags = ',"gesture":' + !!(deck && deck.gesture) + ',"hovered":' + !!(deck && deck.hovered);
        lines.push('{"ms":' + (Date.now() - startedAt) + flags + "," + json.slice(1));
    }

    IpcHandler {
        target: "isladevtrace"

        function start(screen: string, path: string): string {
            root.screen = screen;
            root.path = path;
            root.lines = [];
            root.startedAt = Date.now();
            root.sample();
            frames.running = true;
            return "ok";
        }

        function stop(): string {
            if (!frames.running)
                return "idle";
            frames.running = false;
            root.sample();
            const n = root.lines.length;
            writer.path = root.path;
            writer.setText(root.lines.join("\n") + "\n");
            writer.waitForJob();
            root.lines = [];
            return String(n);
        }

        function state(): string {
            return frames.running ? "tracing " + root.screen + " " + root.lines.length : "idle";
        }
    }

    // The deck snapshot logic of DeckDev, without a second IPC target.
    DeckDev {
        id: snapshot

        enabled: false
    }

    FrameAnimation {
        id: frames

        onTriggered: root.sample()
    }

    FileView {
        id: writer

        preload: false
        blockWrites: true
    }
}
