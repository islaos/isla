// A media slot of the resting pill: opens to 28 px while something plays and fades its content in, so music slides into the pill.
import QtQuick
import qs.services.state

// The album art (20 px, at the slot's start) or the equalizer (at its
// end) lives in one of these; 28 px is the content plus the 8 px gap to
// the clock (mock compact.css `.has-media .i-slot`). Opening takes
// 320 ms OutCubic, closing 240 ms; 140 ms with no slide under reduced
// motion.
Item {
    property bool open: false

    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: open ? 28 : 0
    height: 32
    clip: true
    opacity: open ? 1 : 0

    Behavior on width {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : 320
            easing.type: Easing.OutCubic
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 140 : 240
            easing.type: Easing.OutCubic
        }
    }
}
