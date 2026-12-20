// The alert of a bubble or an ear: an accent glow and ring behind its body, pulsing while it beats.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.ui.wave

Item {
    id: root

    property bool alert: false
    property bool beating: false
    property real radius: 16
    property real topRadius: 0

    anchors.fill: parent

    // The alert's glow and 1.5 to 2 px ring (SPEC 4.3; static under
    // reduced motion). Both ends are drawn once and never change while it
    // pulses: the pulse animates only opacities, so no geometry, blur or
    // shadow is recomputed per frame and no script runs, and it steps on
    // this window's frames only (WaveLoop). The glow crossfades its low and
    // high shadows (cached; at mid pulse within 0.06 alpha of the
    // intermediate shadow at its brightest); the high ring fades in over
    // the low one, exactly 0.6 + 0.4 p inside the low ring's 1.5 px.
    RectangularShadow {
        id: glowLow

        anchors.fill: parent
        visible: root.alert
        radius: root.radius
        blur: 10
        spread: 1
        offset.y: 2
        color: Qt.alpha(Theme.accent, 0.35)
        cached: true
    }
    RectangularShadow {
        id: glowHigh

        anchors.fill: parent
        visible: root.alert
        radius: root.radius
        blur: 22
        spread: 6
        offset.y: 3
        color: Qt.alpha(Theme.accent, 0.6)
        cached: true
    }
    // Filled accent shapes under the body: the band outside it is the ring.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1.5
        visible: root.alert
        color: Qt.alpha(Theme.accent, 0.6)
        topLeftRadius: root.topRadius
        topRightRadius: root.topRadius
        bottomLeftRadius: root.radius + 1.5
        bottomRightRadius: root.radius + 1.5
        antialiasing: true
    }
    Rectangle {
        id: ringHigh

        anchors.fill: parent
        anchors.margins: -2
        visible: root.alert
        color: Theme.accent
        topLeftRadius: root.topRadius
        topRightRadius: root.topRadius
        bottomLeftRadius: root.radius + 2
        bottomRightRadius: root.radius + 2
        antialiasing: true
    }

    // Over 1.1 s the low glow fades out and back while the high glow and
    // ring fade in and out; at rest the low pose, the high one under
    // reduced motion.
    WaveLoop {
        target: glowLow
        prop: "opacity"
        keys: [1, 0, 1]
        durations: [550, 550]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: Theme.reducedMotion ? 0 : 1
        running: root.alert && root.beating
    }
    WaveLoop {
        target: glowHigh
        prop: "opacity"
        keys: [0, 1, 0]
        durations: [550, 550]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: Theme.reducedMotion ? 1 : 0
        running: root.alert && root.beating
    }
    WaveLoop {
        target: ringHigh
        prop: "opacity"
        keys: [0, 1, 0]
        durations: [550, 550]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: Theme.reducedMotion ? 1 : 0
        running: root.alert && root.beating
    }
}
