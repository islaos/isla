// The ringing bell: an accent tinted disc that pulses, its glyph dinging (static under reduced motion).
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.wave

// Mock .f-bell: 36 px disc at the accent 18 %, a 6 px accent ring pulsing
// out every 1.1 s, the bell glyph swinging 14, -12, 6 degrees. `disc`
// false keeps only the glyph (the timer card's ring face).
Item {
    id: bell

    property bool ringing: true
    property bool disc: true
    // The 18 % accent fill of the disc; off, only the pulse ring shows.
    property bool tint: true
    property bool glyphShown: true
    property real size: 36
    property real glyphSize: 19
    // The pulse animates the ring's margins, border and opacity (alpha 0.55
    // times 1 to 0) and the glyph's swing directly, on this window's frames
    // only (WaveLoop): no script per frame, no other window woken.
    readonly property bool moving: ringing && visible && !Theme.reducedMotion

    implicitWidth: size
    implicitHeight: size

    // The box-shadow pulse: a ring outside the disc, 0 to 6 px wide, fading.
    Item {
        anchors.centerIn: parent
        width: bell.size
        height: bell.size
        visible: bell.disc && bell.moving

        Rectangle {
            id: ring

            anchors.fill: parent
            // Qt clamps a radius to half the smaller side: a circle at any size.
            radius: 1000
            color: "transparent"
            border.width: 0
            border.color: Qt.alpha(Theme.accent, 0.55)
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: bell.disc && bell.tint ? Theme.accentTint : "transparent"
        border.width: bell.disc && bell.tint && bell.ringing && Theme.reducedMotion ? 2 : 0
        border.color: Theme.accent

        Glyph {
            id: glyph

            anchors.centerIn: parent
            size: bell.glyphSize
            color: Theme.accent
            text: String.fromCodePoint(0xF009E)
            visible: bell.glyphShown
            transformOrigin: Item.Top
        }
    }

    // 1.1 s a beat: the ring out to 6 px and faded over 550 ms InOutSine
    // and back; the glyph to 14, -12 and 6 degrees in 165 ms steps, held
    // to the half beat, back to 0 in 165 ms, then still.
    WaveLoop {
        target: ring
        prop: "anchors.margins"
        keys: [0, -6, 0]
        durations: [550, 550]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 0
        running: bell.moving
    }
    WaveLoop {
        target: ring
        prop: "border.width"
        keys: [0, 6, 0]
        durations: [550, 550]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 0
        running: bell.moving
    }
    WaveLoop {
        target: ring
        prop: "opacity"
        keys: [1, 0, 1]
        durations: [550, 550]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 1
        running: bell.moving
    }
    WaveLoop {
        target: glyph
        prop: "rotation"
        keys: [0, 14, -12, 6, 6, 0, 0]
        durations: [165, 165, 165, 55, 165, 385]
        rest: 0
        running: bell.moving
    }
}
