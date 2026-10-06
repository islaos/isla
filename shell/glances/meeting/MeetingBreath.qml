// The island breathing at a meeting's start: an accent ring and glow around the pill, 2.4 s a cycle.
import QtQuick
import QtQuick.Effects
import qs.glances.meeting.live
import qs.services.state
import qs.ui

// calendar-final SPEC 6.1, start (0 to T+3): while the island shows the
// meeting (its glance or its waiting room) the body gets a 1.5 to 2 px
// accent ring and a 10 to 26 px accent glow, 2.4 s ease-in-out; a steady
// 2 px ring under reduced motion. IslaWindow draws it under the pill and
// hands it the deck and the IslaShape.
Item {
    id: breath

    required property var deck
    required property IslaShape shape
    property real phase: 0

    readonly property bool on: LiveMeeting.phase === "start" && deck !== null && (deck.currentKey === "meeting" || deck.openKey === "meeting")
    readonly property real k: Theme.reducedMotion ? 1 : phase

    visible: on
    x: shape.x + shape.shoulder
    width: shape.bodyWidth
    height: shape.bodyHeight

    SequentialAnimation on phase {
        running: breath.on && !Theme.reducedMotion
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
        radius: breath.shape.clampedRadius
        blur: Theme.reducedMotion ? 0 : 10 + 16 * breath.k
        spread: 1 + breath.k
        offset.y: 2 + breath.k
        color: Qt.alpha(Theme.accent, 0.35 + 0.25 * breath.k)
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
        border.color: Theme.accent
    }
}
