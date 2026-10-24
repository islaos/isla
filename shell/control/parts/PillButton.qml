// A Control center button: a capsule with a bold verb, quiet on the fill or primary on the accent, 36 px tall or 32 small.
import QtQuick
import qs.services.state
import qs.ui.motion

// HANDOFF "Button": height 36, padding 0 16, radius 18, 13 bold (small:
// 32, 0 12, 16, 12 bold). Quiet: `fill`, hover `fillHover` faded in by
// opacity over it (HoverFill); primary: `accent` with `inkOnAccent`, hover
// the accent mixed 14% toward the ink (two opaque ends). Pressed: fill
// press over either. `focused` shows the keyboard ring.
Rectangle {
    id: button

    property string text
    property bool small: false
    property bool primary: false
    property bool focused: false

    signal clicked

    implicitWidth: label.implicitWidth + (small ? 24 : 32)
    implicitHeight: small ? 32 : 36
    radius: height / 2
    color: !primary ? Theme.fill : mouse.hot && !mouse.pressed ? Theme.mix(Theme.accent, Theme.ink, 0.14) : Theme.accent

    Behavior on color {
        enabled: button.primary && !Theme.reducedMotion

        ColorAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: clicked()

    HoverFill {
        radius: button.radius
        color: Theme.fillHover
        under: Theme.fill
        on: !button.primary && mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: button.radius
        color: Theme.fillPress
        under: button.primary ? "transparent" : Theme.fill
        on: mouse.pressed
        instant: true
    }

    Text {
        id: label

        anchors.centerIn: parent
        text: button.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(button.small ? 12 : 13)
        font.weight: Font.Bold
        color: button.primary ? Theme.inkOnAccent : Theme.ink
        renderType: Theme.textRendering
    }

    Ring {
        shown: button.focused
        cornerRadius: button.radius
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
