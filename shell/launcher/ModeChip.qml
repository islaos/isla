// One of the launcher field's mode chips (=, :, >): a 32 px circle on the fill, the accent while its mode is on.
import QtQuick
import qs.services.state
import qs.ui.motion

// HANDOFF slice 12: 32 x 32, radius 16, `fill`, the prefix 13 bold in
// ink dim; the active mode `accent` with its ink. The accent fades in by
// opacity over the fill (HoverFill), never a colour animation between the
// translucent fill and the opaque accent. Hover tops the fill up to
// `fillHover`; a click toggles the mode.
Rectangle {
    id: chip

    property string prefix
    property string label
    property bool active: false

    signal clicked

    implicitWidth: 32
    implicitHeight: 32
    radius: 16
    color: Theme.fill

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
    HoverFill {
        radius: 16
        color: Theme.accent
        on: chip.active
    }

    Text {
        anchors.centerIn: parent
        text: chip.prefix
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: chip.active ? Theme.inkOnAccent : Theme.inkDim
        renderType: Theme.textRendering
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
