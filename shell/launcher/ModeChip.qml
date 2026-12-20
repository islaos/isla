// One of the launcher field's mode chips (=, :, >): a 32 px circle on the fill, toggled (accent glyph and dot) while its mode is on.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

// 32 x 32, radius 16, `fill`, the mode's glyph in ink dim. The active
// mode is the mock's "toggled" chip: a transparent face, the glyph in the
// accent and a 4 px accent dot under it. Hover tops the fill up to
// `fillHover`; a click toggles the mode.
Rectangle {
    id: chip

    property string prefix
    // The mode's glyph (calculator, emoticon, clipboard), as the mock draws the chip.
    property string glyph
    property string label
    property bool active: false

    signal clicked

    implicitWidth: 32
    implicitHeight: 32
    radius: 16
    color: active ? "transparent" : Theme.fill

    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: active
    Accessible.onPressAction: clicked()

    HoverFill {
        radius: 16
        color: Theme.fillHover
        under: Theme.fill
        on: !chip.active && mouse.hot && !mouse.pressed
    }

    Glyph {
        anchors.centerIn: parent
        size: 14
        text: chip.glyph
        color: chip.active ? Theme.accent : Theme.inkDim
    }

    Rectangle {
        x: (parent.width - width) / 2
        y: parent.height - 7
        width: 4
        height: 4
        radius: 2
        color: Theme.accent
        opacity: chip.active ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.reducedMotion ? 0 : 140
                easing.type: Easing.OutCubic
            }
        }
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
