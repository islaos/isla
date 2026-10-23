// A Control center round button: a 32 px circle with an 18 px glyph, transparent at rest, the fill under a moving pointer.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Round button" (not filled): transparent, hover `fill` faded by
// opacity (HoverFill: the same RGB at both ends), pressed `fillPress`.
// `focused` shows the keyboard ring; activate() is its click, for a head's
// trailing control.
Item {
    id: button

    property string glyph
    property string label
    property bool focused: false

    signal clicked

    function activate() {
        clicked();
    }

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
        color: Theme.ink
        text: button.glyph
    }

    Ring {
        shown: button.focused
        cornerRadius: 16
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
