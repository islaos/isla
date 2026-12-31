// The greeter's keyboard layout chip: the keyboard glyph and the layout's code on a pill; a press switches to the next layout.
import QtQuick
import qs.greeter.parts
import qs.services.lock
import qs.services.state
import qs.ui

// 28 high, radius 14, `fill`, the code `fs(12)` bold `inkDim` (the mock's
// LayoutChip). Hidden when Hyprland reports no layout.
Item {
    id: chip

    implicitWidth: row.width + 20
    implicitHeight: 28
    visible: LockKeyboard.layoutCode !== ""
    activeFocusOnTab: true
    Keys.onReturnPressed: LockKeyboard.next()
    Keys.onEnterPressed: LockKeyboard.next()
    Keys.onSpacePressed: LockKeyboard.next()

    Accessible.role: Accessible.Button
    Accessible.name: qsTrId("greeter.greeterChip.keyboardLayout").arg(LockKeyboard.layoutCode)
    Accessible.onPressAction: LockKeyboard.next()

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.fill
    }
    GreeterPress {
        radius: 14
        ringed: chip.activeFocus
        onClicked: LockKeyboard.next()
    }

    Row {
        id: row

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            color: Theme.inkDim
            text: Theme.glyph.keyboard
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: LockKeyboard.layoutCode
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
