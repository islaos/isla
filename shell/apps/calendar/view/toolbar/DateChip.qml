// The toolbar's date chip: the month or the week range (15 px bold) and a chevron that turns while the jump popover is open.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion
import "../calendar-days.js" as Days
import "../kit/glyphs.js" as G

Rectangle {
    id: chip

    required property var view
    readonly property bool open: view.popover === "jump"

    implicitWidth: row.implicitWidth + 26
    implicitHeight: 34
    radius: 17
    color: "transparent"

    HoverFill {
        anchors.fill: parent
        radius: chip.radius
        color: Theme.fill
        on: chip.open || mouse.containsMouse
    }

    Row {
        id: row

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Days.chipTitle(chip.view.mode, chip.view.day)
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: G.chevronDown
            size: 16
            color: Theme.inkDim
            rotation: chip.open ? 180 : 0

            Behavior on rotation {
                NumberAnimation {
                    duration: Theme.reducedMotion ? 0 : 200
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.open ? chip.view.closePopover() : chip.view.openJump()
    }

    Component.onCompleted: view.jumpAnchor = chip
}
