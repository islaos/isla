// A settings switch: 36 x 22, the knob slides right on the accent when on.
import QtQuick
import qs.services.state
import qs.ui.motion

// Kit "Toggle": off, a `well` track with a border; on, the accent with
// the knob in its ink; the knob widens 4 px while held. Space or Enter flips it with keyboard
// focus; `available: false` ignores input (its row fades it).
Rectangle {
    id: toggle

    property bool checked: false
    property bool available: true
    property string label

    signal toggled(bool value)

    function flip() {
        if (available)
            toggled(!checked);
    }

    implicitWidth: 36
    implicitHeight: 22
    radius: 11
    color: Theme.well
    border.width: 1
    border.color: checked ? Theme.accent : Theme.border
    activeFocusOnTab: available

    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.onPressAction: flip()
    Keys.onSpacePressed: flip()
    Keys.onReturnPressed: flip()
    Keys.onEnterPressed: flip()

    // The accent track fades in by opacity over the fill track.
    HoverFill {
        anchors.fill: parent
        radius: toggle.radius
        color: Theme.accent
        on: toggle.checked
        duration: Theme.reducedMotion ? 0 : 200
    }

    // 0 off to 1 on, and 0 to 4 px of stretch while held (the knob widens
    // toward where it is heading, its far edge staying put), each its own
    // tween as in the kit so a press mid slide never jerks the knob.
    property real slide: checked ? 1 : 0
    property real stretch: mouse.pressed && available ? 4 : 0

    Behavior on slide {
        enabled: !Theme.reducedMotion

        NumberAnimation {
            duration: 200
            easing.type: Easing.OutCubic
        }
    }
    Behavior on stretch {
        enabled: !Theme.reducedMotion

        NumberAnimation {
            duration: 120
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        x: 3 + toggle.slide * (14 - toggle.stretch)
        y: 3
        width: 16 + toggle.stretch
        height: 16
        radius: 8
        color: toggle.checked ? Theme.inkOnAccent : Theme.knob

        // The mock's knob shadow (0 1px 2px): a soft dark edge one px low.
        Rectangle {
            z: -1
            y: 1
            width: parent.width
            height: parent.height + 1
            radius: parent.radius + 0.5
            color: Theme.shadow
            opacity: 0.36
        }

        Behavior on color {
            enabled: !Theme.reducedMotion

            ColorAnimation {
                duration: 200
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 14
        color: "transparent"
        border.width: 2
        border.color: Theme.ink
        visible: toggle.activeFocus
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: toggle.available
        cursorShape: Qt.PointingHandCursor
        onClicked: toggle.flip()
    }
}
