// Dev IPC (target isladevframes): when a monitor's island window (or the switcher's, the overview's, the Features map's, polkit's or Annotate's and Capture's overlay, or its wallpaper) swaps its frames, for frame rate measurements (tools/perf/frame-rate.sh).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.overview
import qs.services.annotate
import qs.services.island
import qs.services.guide
import qs.services.polkit
import qs.services.wallpaper
import qs.switcher

// `qs ipc call isladevframes start DP-2` starts recording the time of
// every frame DP-2's island swaps (`switcher@DP-2`, `overview@DP-2`,
// `polkit@DP-2`, `guide@DP-2`: the window switcher's, the overview's, the
// polkit dialog's or the Features map's overlay there, while it is
// mapped; `annotate@DP-2`: Annotate's
// and Capture's layer there, while a session runs; `wallpaper@DP-2`:
// Isla's wallpaper layer there); `stop` stops and answers
// the gaps between consecutive frames in ms, space separated ("" when
// fewer than two). The swap arrives on the GUI thread, so a busy GUI
// thread shows as late frames, which is the point. One push per frame,
// only between start and stop.
Scope {
    id: root

    // At 240 Hz this is a minute.
    readonly property int maxFrames: 14400

    // What is recorded: a monitor's island, or `switcher@<monitor>` or
    // `overview@<monitor>` or `polkit@<monitor>`, whose window exists only while the overlay is
    // mapped, so it is followed.
    property string recorded: ""
    readonly property var overlay: recorded.startsWith("switcher@") ? Switcher.overlays : recorded.startsWith("overview@") ? Overview.overlays : recorded.startsWith("polkit@") ? Polkit.overlays : recorded.startsWith("guide@") ? Guide.overlays : null
    readonly property string at: recorded.substring(recorded.indexOf("@") + 1)
    readonly property QtObject window: recorded === "" ? null : recorded.startsWith("wallpaper@") ? (Wallpaper.layers[at]?.frames ?? null) : recorded.startsWith("annotate@") ? (Annotate.screen === at ? (Annotate.probe?.Window.window ?? null) : null) : overlay ? (overlay[at] ?? null) : (Decks.deck(recorded)?.pos.window ?? null)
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

        // The overview's open latency, before `stop`: ms from
        // Overview.open() to each of the first `count` frames swapped
        // after it, space separated (the first draws the card where its
        // motion starts, the next ones its steps).
        function lead(count: int): string {
            const from = Overview.openedAt;
            return root.times.filter(t => t >= from).slice(0, count).map(t => t - from).join(" ");
        }

        // The first frame recorded since `start`, in ms since the epoch
        // ("" before one), for an open's latency from the caller's clock.
        function first(): string {
            return root.times.length > 0 ? String(root.times[0]) : "";
        }

        function start(screen: string): string {
            if (!screen.includes("@") && !Decks.deck(screen)?.pos.window)
                return "no window";
            root.times = [];
            root.recorded = screen;
            return "ok";
        }

        function stop(): string {
            const t = root.times;
            root.recorded = "";
            root.times = [];
            const gaps = [];
            for (let i = 1; i < t.length; i++)
                gaps.push(t[i] - t[i - 1]);
            return gaps.join(" ");
        }
    }
}
