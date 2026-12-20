// Isla Viewer's frame motion: the springs Info and the docked folder strip open on, stepped on the window's frames.
import QtQuick
import qs.ui

// `info` is Info's width plus its gap (0 closed), `strip` the docked
// strip's height plus its gap; `stripMoving` is true while it springs.
QtObject {
    id: motion

    required property bool infoOpen
    required property bool stripDocked
    required property var window
    readonly property real info: infoSpring.value
    readonly property real strip: stripSpring.value
    readonly property bool stripMoving: stripSpring.moving

    readonly property Spring infoSpring: Spring {
        target: motion.infoOpen ? 332 : 0
        response: 0.42
        dampingFraction: 0.9
        epsilon: 0.5
        window: motion.window
    }
    readonly property Spring stripSpring: Spring {
        target: motion.stripDocked ? 92 : 0
        response: 0.42
        dampingFraction: 0.9
        epsilon: 0.5
        window: motion.window
    }
}
