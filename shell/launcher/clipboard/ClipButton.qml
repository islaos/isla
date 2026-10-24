// A clipboard row's trailing button (Pin, Delete): a 32 px circle with an 18 px glyph, the fill under a moving pointer.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Round button" (not filled): transparent, hover `fill` faded by
// opacity, pressed `fillPress`. The glyph is ink dim, ink under the
// pointer, the accent when `lit` (a pinned item's Pin).
Item {
    id: button

    property string glyph
    property string label
    property bool lit: false

    signal clicked

    implicitWidth: 32
    implicitHeight: 32

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()

    HoverFill {
        radius: 16
        color: Theme.fill
        on: mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: 16
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }

    Glyph {
        anchors.centerIn: parent
        size: 18
        color: button.lit ? Theme.accent : mouse.hot ? Theme.ink : Theme.inkDim
        text: button.glyph
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
