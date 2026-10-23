// The 40x24 calendar switch: accent track and an on-accent knob when on.
import QtQuick
import qs.services.state
import qs.ui.motion

Rectangle {
    id: sw

    property bool checked: false
    property string label

    signal toggled(bool value)

    implicitWidth: 40
    implicitHeight: 24
    radius: 12
    color: Theme.fillHover
    activeFocusOnTab: true

    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: checked
    Keys.onSpacePressed: sw.toggled(!sw.checked)

    // The accent track fades in by opacity over the rest track.
    HoverFill {
        anchors.fill: parent
        radius: sw.radius
        color: Theme.accent
        on: sw.checked
        duration: 200
    }

    Rectangle {
        y: 3
        x: sw.checked ? 19 : 3
        width: 18
        height: 18
        radius: 9
        color: sw.checked ? Theme.inkOnAccent : Theme.knob

        Behavior on x {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 240
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled(!sw.checked)
    }
}
