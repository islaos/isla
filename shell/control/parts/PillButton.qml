// A Control center button: a capsule with a bold verb (and a glyph before it, or a chevron after it), quiet on the fill, primary on the accent or destructive on danger, 36 px tall or 32 small.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// HANDOFF "Button": height 36, padding 0 16, radius 18, 13 bold, gap 8,
// glyph 16 (small: 32, 0 12, 16, 12 bold). Quiet: `fill`, hover `fillHover` faded in by
// opacity over it (HoverFill); primary: `accent` with `inkOnAccent`, and
// destructive (`danger`): `danger` with `inkOnDanger`, hover the face mixed
// 14% toward the ink (two opaque ends). Pressed: fill press over any.
// `focused` shows the keyboard ring.
Rectangle {
    id: button

    property string text
    property string glyph
    // After the label (a pick list's chevron); same size and colour.
    property string trailing
    property bool small: false
    // Keycaps after the label ("Super", "C"), each its own cap.
    property var keys: []
    property bool primary: false
    property bool danger: false
    // No face until hover (the concept's quiet variant).
    property bool quiet: false
    readonly property bool solid: primary || danger
    readonly property color face: danger ? Theme.danger : Theme.accent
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
    color: quiet ? "transparent" : !solid ? Theme.fill : mouse.hot && !mouse.pressed ? Theme.mix(face, Theme.ink, 0.14) : face

    Behavior on color {
        enabled: button.solid && !Theme.reducedMotion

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
        under: button.quiet ? "transparent" : Theme.fill
        on: !button.solid && mouse.hot && !mouse.pressed
    }
    HoverFill {
        radius: button.radius
        color: Theme.fillPress
        under: button.solid || button.quiet ? "transparent" : Theme.fill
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
            color: button.danger ? Theme.inkOnDanger : button.primary ? Theme.inkOnAccent : Theme.ink
            renderType: Theme.textRendering
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: button.keys

                delegate: Rectangle {
                    id: cap

                    required property string modelData

                    width: capLabel.implicitWidth + 14
                    height: capLabel.implicitHeight + 6
                    radius: 8
                    color: Theme.chip

                    Text {
                        id: capLabel

                        anchors.centerIn: parent
                        text: cap.modelData
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(11)
                        font.weight: Font.Bold
                        color: Theme.inkDim
                        renderType: Theme.textRendering
                    }
                }
            }
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.trailing !== ""
            size: 16
            color: label.color
            text: button.trailing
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
