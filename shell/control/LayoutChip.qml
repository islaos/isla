// The Control center's keyboard layout chip: the layout's code on a fill pill; a click switches to the next layout and its OSD shows.
import QtQuick
import Quickshell
import qs.control.parts
import qs.services.state
import qs.services.system
import qs.ui
import qs.ui.motion

// HANDOFF "Layout chip": 32 high, padding 0 12, gap 8, radius 16, `fill`
// (`fillHover` under a moving pointer); `translate` 16 and the code 12
// bold. `hyprctl switchxkblayout all next`, as Super+Space does; the
// layout OSD follows Hyprland's event (Osd).
Rectangle {
    id: chip

    property bool focused: false

    function activate() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
    }

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 32
    radius: 16
    color: Theme.fill

    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("control.layoutChip.keyboardLayoutSwitch").arg(Osd.layoutName || Osd.layoutCode)
    Accessible.onPressAction: activate()

    // fillHover and fillPress over the chip's fill, as overlays of the
    // ink whose alpha tops the fill up to the token's.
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

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: Theme.ink
            text: Theme.glyph.translate
        }
        // The new layout lands in the chip itself (the layout OSD cannot
        // show over the open screen): the code rises 6 px into place and
        // fades in, 200 ms OutCubic; under reduced motion it just swaps.
        Text {
            id: code

            anchors.verticalCenter: parent.verticalCenter
            text: Osd.layoutCode
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
            onTextChanged: if (!Theme.reducedMotion && chip.visible)
                arrive.restart()
            transform: Translate {
                id: lift
            }

            ParallelAnimation {
                id: arrive

                NumberAnimation {
                    target: lift
                    property: "y"
                    from: 6
                    to: 0
                    duration: 200
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: code
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Ring {
        shown: chip.focused
        cornerRadius: 16
    }

    MotionArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.activate()
    }
}
