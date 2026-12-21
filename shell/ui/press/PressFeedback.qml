// Press scale and keyboard focus ring of a row or tile in one item, to drop inside the surface that sinks.
import QtQuick

// Put it inside the surface and bind `scale: feedback.value` on that surface.
// `pressed` sinks it by `amount` (a light spring, see PressSpring); `ring`
// shows the keyboard focus ring around it (KeyFocusRing), never after a click.
Item {
    id: feedback

    property alias pressed: spring.pressed
    property alias amount: spring.amount
    property alias ring: ringItem.shown
    // The corners of the surface it sits in; the ring follows them.
    property real radius: (parent as Rectangle)?.radius ?? 0
    readonly property real value: spring.value

    anchors.fill: parent

    PressSpring {
        id: spring
    }

    KeyFocusRing {
        id: ringItem

        radius: feedback.radius
    }
}
