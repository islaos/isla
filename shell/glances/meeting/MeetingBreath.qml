// The island breathing at a meeting's start: an accent ring and glow around the pill, 2.4 s a cycle.
import QtQuick
import QtQuick.Effects
import qs.glances.meeting.live
import qs.services.state
import qs.ui

// calendar-final SPEC 6.1 and live.css cl-breathe, start (0 to T+3) while
// the waiting room is open on the island (Esc folding it, Join or T+3
// stop it): a 1.5 px ring at 0.55 and a 10 px glow (spread 1) at 0.18
// swell to a 2 px solid ring and a 26 px glow (spread 6) at 0.38, 2.4 s
// ease-in-out; a steady 2 px ring without glow under reduced motion.
// IslaWindow draws it under the pill and hands it the deck and the
// IslaShape.
Item {
    id: breath

    required property var deck
    required property IslaShape shape
    property real phase: 0

    readonly property bool on: LiveMeeting.phase === "start" && deck !== null && deck.openKey === "meeting"
    readonly property real k: Theme.reducedMotion ? 1 : phase

    visible: on
    x: shape.x + shape.shoulder
    width: shape.bodyWidth
    height: shape.bodyHeight

    SequentialAnimation on phase {
        running: breath.on && breath.visible && !Theme.reducedMotion
        loops: Animation.Infinite

        NumberAnimation {
            from: 0
            to: 1
            duration: 1200
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0
            duration: 1200
            easing.type: Easing.InOutSine
        }
    }

    RectangularShadow {
        anchors.fill: parent
        visible: !Theme.reducedMotion
        radius: breath.shape.clampedRadius
        blur: 10 + 16 * breath.k
        spread: 1 + 5 * breath.k
        color: Qt.alpha(Theme.accent, 0.18 + 0.2 * breath.k)
    }

    // The ring, its square top hidden above the screen edge.
    Rectangle {
        readonly property real w: 1.5 + 0.5 * breath.k
        readonly property real above: breath.shape.clampedRadius + 4

        x: -w
        y: -above
        width: parent.width + 2 * w
        height: parent.height + w + above
        radius: breath.shape.clampedRadius + w
        color: "transparent"
        border.width: w
        border.color: Qt.alpha(Theme.accent, 0.55 + 0.45 * breath.k)
    }
}
