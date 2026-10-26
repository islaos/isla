// The island body's width, height and radius springs, and when the glance pager drives them directly.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.wave

// The pill chases the activity on screen with the growing pairs (width
// 0.44 / 0.74, height 0.5 / 0.72) or the shrinking ones (0.38 / 0.86,
// 0.4 / 0.88); the radius always 0.42 / 0.9. The pair is chosen when the
// activity changes or the pager jumps, never mid-flight. Once the morph
// into a `direct` activity (the pager) settles, the springs follow its
// size frame by frame, so the pill and its content never drift.
QtObject {
    id: motion

    // The Activity on screen, the pager and its deck.
    property Activity current: null
    property Activity pager: null
    property var deck: null
    property real restHeight: 32
    // The island's window, whose frames step the springs (Spring.window),
    // as the deck's own springs have it.
    readonly property QtObject window: deck ? deck.pos.window : null

    property bool growing: false
    property bool morphing: false
    readonly property bool direct: current !== null && current.direct === true && !morphing
    readonly property real width: widthSpring.value
    readonly property real height: heightSpring.value
    readonly property real radius: radiusSpring.value

    function startMorph() {
        morphing = true;
        settleCheck.restart();
    }

    onCurrentChanged: {
        growing = current !== null && current !== pager && current.name !== "huddle-ring";
        startMorph();
    }

    // An ear went back behind the island (gestures SPEC 2.5): a 2 to 3 px
    // swell from +90 px/s of width velocity. The morph stops the springs
    // following the pager so the kick plays out.
    readonly property Connections swallows: Connections {
        target: motion.deck ? motion.deck.bubbles : null

        function onSwallowed() {
            if (Theme.reducedMotion)
                return;
            motion.startMorph();
            motion.widthSpring.velocity += 90;
            motion.widthSpring.kick();
        }
    }

    // A far jump (Deck.jumpStarting): picks the pair from the destination
    // size `to` ({ w, h }) and stops following the pager before the
    // position snaps, so the pill springs to the new glance.
    function prepareJump(to) {
        growing = to.w > widthSpring.value || to.h > heightSpring.value;
        startMorph();
    }

    // Stepped by the island's frames alone (Waves.windowSpring).
    readonly property var widthSpring: Waves.windowSpring(motion, {
        target: Qt.binding(() => motion.current ? motion.current.implicitWidth : 200),
        follow: Qt.binding(() => motion.direct),
        window: Qt.binding(() => motion.window),
        response: Qt.binding(() => motion.growing ? 0.44 : 0.38),
        dampingFraction: Qt.binding(() => motion.growing ? 0.74 : 0.86)
    })
    readonly property var heightSpring: Waves.windowSpring(motion, {
        target: Qt.binding(() => motion.current ? motion.current.implicitHeight : motion.restHeight),
        follow: Qt.binding(() => motion.direct),
        window: Qt.binding(() => motion.window),
        response: Qt.binding(() => motion.growing ? 0.5 : 0.4),
        dampingFraction: Qt.binding(() => motion.growing ? 0.72 : 0.88)
    })
    readonly property var radiusSpring: Waves.windowSpring(motion, {
        target: Qt.binding(() => motion.current ? motion.current.radius : motion.restHeight / 2),
        follow: Qt.binding(() => motion.direct),
        window: Qt.binding(() => motion.window),
        response: 0.42,
        dampingFraction: 0.9
    })

    // The morph is over once the three springs rest and no jump fades:
    // checked when one of them changes, and once 16 ms after the morph
    // starts (a morph whose springs never move).
    readonly property bool settled: !widthSpring.moving && !heightSpring.moving && !radiusSpring.moving && !(deck && deck.jumping)
    onSettledChanged: if (settled && morphing && !settleCheck.running)
        morphing = false

    readonly property Timer settleCheck: Timer {
        id: settleCheck

        interval: 16
        onTriggered: if (motion.settled)
            motion.morphing = false
    }
}
