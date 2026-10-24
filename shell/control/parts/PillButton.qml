// A Control center button: a capsule with a bold verb (and a glyph before it), quiet on the fill or primary on the accent, 36 px tall or 32 small.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Button": height 36, padding 0 16, radius 18, 13 bold, gap 8,
// glyph 16 (small: 32, 0 12, 16, 12 bold). Quiet: `fill`, hover `fillHover` faded in by
// opacity over it (HoverFill); primary: `accent` with `inkOnAccent`, hover
// the accent mixed 14% toward the ink (two opaque ends). Pressed: fill
// press over either. `focused` shows the keyboard ring.
Rectangle {
    id: button

    property string text
    property string glyph
    property bool small: false
    property bool primary: false
    property bool focused: false
    // Off: faded to 0.34, no hover, no pointer, no press (HANDOFF "disabled").
    property bool available: true

    signal clicked

    function press() {
        if (available)
            clicked();
    }

    implicitWidth: content.implicitWidth + (small ? 24 : 32)
    implicitHeight: small ? 32 : 36
    radius: height / 2
    opacity: available ? 1 : 0.34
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
    Accessible.onPressAction: press()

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

    Row {
        id: content

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.glyph !== ""
            size: 16
            color: label.color
            text: button.glyph
        }
        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(button.small ? 12 : 13)
            font.weight: Font.Bold
            color: button.primary ? Theme.inkOnAccent : Theme.ink
            renderType: Theme.textRendering
        }
    }

    Ring {
        shown: button.focused && button.available
        cornerRadius: button.radius
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        enabled: button.available
        cursorShape: Qt.PointingHandCursor
        onClicked: button.press()
    }
}
