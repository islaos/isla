// The input level meter on the Sound page: a 4 px bar whose success-coloured level follows the microphone's peak, sampled 30 times a second while shown.
import QtQuick
import Quickshell.Services.Pipewire
import qs.services.state

// HANDOFF "Group Input": 4 high, radius 2, `fill` track, `success` level.
// PwNodePeakMonitor runs a capture stream on `node` only while `live` (the
// page on screen, the input not muted), and its `peak` changes on every
// PipeWire quantum (about 47 a second at 1024 frames, many more at low
// latency). Rather than a binding per quantum, a 30 Hz timer, running
// only while live, reads it into the bar, in whole pixels, so the island
// redraws at most 30 times a second while the level moves (no easing:
// an animation between samples kept it drawing every frame). The peak is
// shown on a -60 to 0 dBFS scale.
Rectangle {
    id: meter

    property var node: null
    property bool live: false

    function sample() {
        const db = monitor.peak > 0 ? 20 * Math.log10(monitor.peak) : -60;
        bar.width = Math.round(meter.width * Math.max(0, Math.min(1, (db + 60) / 60)));
    }

    implicitHeight: 4
    radius: 2
    color: Theme.fill
    onLiveChanged: if (!live)
        bar.width = 0

    Accessible.role: Accessible.ProgressBar
    Accessible.name: qsTrId("control.levelMeter.inputLevel")

    PwNodePeakMonitor {
        id: monitor

        node: meter.node
        enabled: meter.live && meter.node !== null
    }

    Rectangle {
        id: bar

        width: 0
        height: parent.height
        radius: parent.radius
        color: Theme.success
    }

    Timer {
        interval: 33
        repeat: true
        running: meter.live && monitor.enabled
        onTriggered: meter.sample()
    }
}
