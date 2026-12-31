// A device's battery on its row: a 24 x 12 outline with its cap, filled in the success colour, and the percentage in tabular digits.
import QtQuick
import qs.services.state

// HANDOFF "Slice 3": outline 1.5 px `inkDim`, radius 4, the fill inset
// 1.5 px in `success`, a 2 x 4 cap 2 px off its right edge; the value in a
// box 4.2 digits wide, right aligned, so it never moves its neighbours.
// `level` is 0 to 1.
Row {
    id: mark

    property real level: 0

    spacing: 8

    Accessible.role: Accessible.StaticText
    Accessible.name: qsTrId("control.batteryMark.battery").arg(percent.text)

    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 12

        Rectangle {
            width: 24
            height: 12
            radius: 4
            color: "transparent"
            border.width: 1.5
            border.color: Theme.inkDim

            Rectangle {
                x: 3
                y: 3
                width: Math.max(0, Math.min(1, mark.level)) * (parent.width - 6)
                height: parent.height - 6
                radius: 1
                color: Theme.success
            }
        }
        Rectangle {
            x: 26
            y: 4
            width: 2
            height: 4
            radius: 1
            color: Theme.inkDim
        }
    }

    Text {
        id: percent

        anchors.verticalCenter: parent.verticalCenter
        width: Math.ceil(digits.advanceWidth * 4.2)
        horizontalAlignment: Text.AlignRight
        text: Math.round(Math.max(0, Math.min(1, mark.level)) * 100) + "%"
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering

        TextMetrics {
            id: digits

            font: percent.font
            text: "0"
        }
    }
}
