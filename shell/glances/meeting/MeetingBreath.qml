// The island breathing at a meeting's start: an accent ring and glow around the pill, 2.4 s a cycle.
import QtQuick
import QtQuick.Effects
import qs.glances.meeting.live
import qs.services.state
import qs.ui
import qs.ui.wave

// calendar-final SPEC 6.1 and live.css cl-breathe, start (0 to T+3) while
// the waiting room is open on the island (Esc folding it, Join or T+3
// stop it): a 1.5 px ring at 0.55 and a 10 px glow (spread 1) at 0.18
// swell to a 2 px solid ring and a 26 px glow (spread 6) at 0.38, 2.4 s
// ease-in-out; a steady 2 px ring without glow under reduced motion.
// IslaWindow draws it under the pill and hands it the deck and the
// IslaShape.
//
// Both ends are drawn once and never change while it breathes: the
// breath animates only opacities, so no geometry, blur or shadow is
// recomputed per frame and no script runs; and it steps on this island's
// frames only (WaveLoop), never waking the other monitors. The glow
// crossfades its low and high shadows (cached; at mid breath within 0.02
// alpha of the intermediate shadow); the high ring fades in over the low
// one, which gives exactly 0.55 + 0.45 k inside the low ring's 1.5 px;
// between them the outer half pixel fades from clear to solid, as the
// growing ring covered it.
Item {
    id: breath

    required property var deck
    required property IslaShape shape

    readonly property bool on: LiveMeeting.phase === "start" && deck !== null && deck.openKey === "meeting"
    readonly property bool reduced: Theme.reducedMotion

    visible: on
    x: shape.x + shape.shoulder
    width: shape.bodyWidth
    height: shape.bodyHeight

    // Over 2.4 s the low glow fades out and back while the high glow and
    // ring fade in and out; at rest the low pose, the high one under
    // reduced motion.
    WaveLoop {
        target: glowLow
        prop: "opacity"
        keys: [1, 0, 1]
        durations: [1200, 1200]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: breath.reduced ? 0 : 1
        running: breath.on && breath.visible && !breath.reduced
    }
    WaveLoop {
        target: glowHigh
        prop: "opacity"
        keys: [0, 1, 0]
        durations: [1200, 1200]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: breath.reduced ? 1 : 0
        running: breath.on && breath.visible && !breath.reduced
    }
    WaveLoop {
        target: ringHigh
        prop: "opacity"
        keys: [0, 1, 0]
        durations: [1200, 1200]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: breath.reduced ? 1 : 0
        running: breath.on && breath.visible && !breath.reduced
    }

    RectangularShadow {
        id: glowLow

        anchors.fill: parent
        visible: !breath.reduced
        radius: breath.shape.clampedRadius
        blur: 10
        spread: 1
        color: Qt.alpha(Theme.accent, 0.18)
        cached: true
    }
    RectangularShadow {
        id: glowHigh

        anchors.fill: parent
        visible: !breath.reduced
        radius: breath.shape.clampedRadius
        blur: 26
        spread: 6
        color: Qt.alpha(Theme.accent, 0.38)
        cached: true
    }

    // The 1.5 px ring, its square top hidden above the screen edge.
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -1.5
        anchors.rightMargin: -1.5
        anchors.bottomMargin: -1.5
        anchors.topMargin: -(breath.shape.clampedRadius + 4)
        radius: breath.shape.clampedRadius + 1.5
        color: "transparent"
        border.width: 1.5
        border.color: Qt.alpha(Theme.accent, 0.55)
    }
    // The 2 px ring, its square top hidden above the screen edge.
    Rectangle {
        id: ringHigh

        anchors.fill: parent
        anchors.leftMargin: -2
        anchors.rightMargin: -2
        anchors.bottomMargin: -2
        anchors.topMargin: -(breath.shape.clampedRadius + 4)
        radius: breath.shape.clampedRadius + 2
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
    }
}
