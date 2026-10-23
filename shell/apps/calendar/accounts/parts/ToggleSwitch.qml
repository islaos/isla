// The 40x24 on/off switch (mock .c-switch): accent track and a sliding knob.
import QtQuick
import qs.services.state
import qs.ui.motion

Rectangle {
    id: toggle

    property bool checked: false
    property string label

    signal toggled(bool on)

    implicitWidth: 40
    implicitHeight: 24
    radius: 12
    color: Theme.fillHover
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Theme.ink

    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.onPressAction: toggle.toggled(!toggle.checked)
    Keys.onSpacePressed: toggle.toggled(!toggle.checked)

    // The accent track fades in by opacity over the rest track, inside the focus ring.
    HoverFill {
        anchors.fill: parent
        anchors.margins: toggle.border.width
        radius: toggle.radius - toggle.border.width
        color: Theme.accent
        on: toggle.checked
        duration: Theme.reducedMotion ? 0 : 200
    }

    Rectangle {
        x: toggle.checked ? 19 : 3
        y: 3
        width: 18
        height: 18
        radius: 9
        color: toggle.checked ? Theme.inkOnAccent : Theme.knob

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
        onClicked: toggle.toggled(!toggle.checked)
    }
}
