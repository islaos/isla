// A Control center small quiet button: a 32 px capsule on the fill with a bold 12 px verb, the fill hover fading in over it.
import QtQuick
import qs.services.state
import qs.ui.motion

// HANDOFF "Button", small and quiet: height 32, padding 0 12, radius 16,
// `fill`; hover `fillHover`, pressed `fillPress`, each an overlay faded by
// opacity over the fill (HoverFill). `focused` shows the keyboard ring.
Rectangle {
    id: button

    property string text
    property bool focused: false

    signal clicked

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 32
    radius: 16
    color: Theme.fill

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: clicked()

    HoverFill {
        radius: 16
        color: Theme.fillHover
        under: Theme.fill
        on: mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: 16
        color: Theme.fillPress
        under: Theme.fill
        on: mouse.pressed
        instant: true
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: button.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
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
