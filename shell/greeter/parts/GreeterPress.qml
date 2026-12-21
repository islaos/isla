// The pointer and keyboard look of a greeter button: the hover fill, the press fill and the focus ring, over its parent, and its clicks.
import QtQuick
import qs.services.state
import qs.ui.motion
import qs.ui.press

// Drop it in an item that has `activeFocusOnTab`; it fills it. `ringed` is
// the keyboard focus (never shown after a click).
Item {
    id: press

    property real radius: 18
    property bool ringed: false
    property color hover: Theme.fill
    property alias hot: mouse.hot

    signal clicked

    anchors.fill: parent

    HoverFill {
        radius: press.radius
        color: press.hover
        on: mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: press.radius
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }
    KeyFocusRing {
        shown: press.ringed
        radius: press.radius
    }
    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: press.clicked()
    }
}
