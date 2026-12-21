// A lock footer button, 64 x 52: an 18 px glyph over its 11 px label, the fill under a moving pointer.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion
import qs.ui.press

// HANDOFF "Slice 14": 64 x 52, radius 14, glyph 18 `ink`, label `fs(11)`
// `inkDim`; hover `fill` faded by opacity (HoverFill), pressed `fillPress`.
Item {
    id: button

    property string glyph
    property string label

    signal clicked

    implicitWidth: 64
    implicitHeight: 52
    activeFocusOnTab: true
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()

    HoverFill {
        radius: 14
        color: Theme.fill
        on: mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: 14
        color: Theme.fillPress
        on: mouse.pressed
        instant: true
    }

    KeyFocusRing {
        shown: button.activeFocus
        radius: 14
    }

    Column {
        anchors.centerIn: parent
        spacing: 4

        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            size: 18
            color: Theme.ink
            text: button.glyph
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: button.label
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
