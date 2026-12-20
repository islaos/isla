// The green ring round a speaking participant: it swells a pixel out and to 0.6 alpha, 1.1 s each way.
import QtQuick
import qs.services.state
import qs.ui.wave

Rectangle {
    id: ring

    // Pixels out from the picture (the surface shows through) and the ring's width.
    property real gap: 1.5
    property real line: 2
    // Swelling.
    property bool running: false
    readonly property real out: -(gap + line)

    anchors.fill: parent
    anchors.margins: out
    // Qt clamps a radius to half the smaller side: a circle at any size.
    radius: 1000
    color: "transparent"
    border.color: Theme.successFill
    border.width: line

    WaveLoop {
        target: ring
        prop: "anchors.margins"
        keys: [ring.out, ring.out - 1, ring.out]
        durations: [1100, 1100]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: ring.out
        running: ring.running
    }
    WaveLoop {
        target: ring
        prop: "border.width"
        keys: [ring.line, ring.line + 1, ring.line]
        durations: [1100, 1100]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: ring.line
        running: ring.running
    }
    WaveLoop {
        target: ring
        prop: "opacity"
        keys: [1, 0.6, 1]
        durations: [1100, 1100]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 1
        running: ring.running
    }
}
