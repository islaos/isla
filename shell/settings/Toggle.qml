// A settings switch: 36 x 22, the knob slides right on the accent when on.
import QtQuick
import qs.services.state
import qs.ui.motion

// Gestures mock `.f-toggle`: off, a fill track with a border; on, the
// accent with the knob in its ink. Space or Enter flips it with keyboard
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
    color: Theme.fill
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

    Rectangle {
        x: toggle.checked ? 17 : 3
        y: 3
        width: 16
        height: 16
        radius: 8
        color: toggle.checked ? Theme.inkOnAccent : Theme.knob

        Behavior on color {
            enabled: !Theme.reducedMotion

            ColorAnimation {
                duration: 200
            }
        }

        Behavior on x {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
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
        anchors.fill: parent
        enabled: toggle.available
        cursorShape: Qt.PointingHandCursor
        onClicked: toggle.flip()
    }
}
