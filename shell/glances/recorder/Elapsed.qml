// A recording's elapsed time, "02:14" bold with tabular digits in a box 4.6 digits wide (6.4 past an hour), ticking once a second only while it is on screen.
import QtQuick
import Quickshell
import qs.services.recorder
import qs.services.state

// HANDOFF "Live text": the box never changes while the digits do, so the
// pill never relayouts each second; the digits sit at its right edge.
// The clock runs only while this text is
// visible (an open view, another glance on screen or a closed panel stop
// it) and a recording runs; it reads the start from Recorder.info, so an
// island restarted mid-recording shows the real elapsed time.
Text {
    id: elapsed

    property real size: 14
    readonly property real started: Recorder.info ? Recorder.info.started : 0
    readonly property int seconds: started > 0 ? Math.max(0, Math.floor((clock.date.getTime() - started) / 1000)) : 0
    readonly property bool hours: seconds >= 3600

    function face(s) {
        const pad = n => String(n).padStart(2, "0");
        const mmss = pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60);
        return s >= 3600 ? Math.floor(s / 3600) + ":" + mmss : mmss;
    }

    width: Math.ceil(digit.advanceWidth * (hours ? 6.4 : 4.6))
    horizontalAlignment: Text.AlignRight
    text: face(seconds)
    elide: Text.ElideNone
    font.family: Theme.font
    font.pixelSize: Theme.fs(size)
    font.weight: Font.Bold
    font.features: {
        "tnum": 1
    }
    color: Theme.ink
    renderType: Theme.textRendering

    TextMetrics {
        id: digit

        font: elapsed.font
        text: "0"
    }

    SystemClock {
        id: clock

        enabled: elapsed.visible && Recorder.recording
        precision: SystemClock.Seconds
    }
}
