pragma ComponentBehavior: Bound

// The click drawing's fixed part: the switch's walls and its ticks, numbered at 1, the middle and the end.
import QtQuick
import qs.services.state

Item {
    id: scale

    property int max: 10
    property real step: 13

    Repeater {
        model: [[28, 26, 1, 138], [76, 26, 1, 138], [28, 164, 49, 1]]

        delegate: Rectangle {
            required property var modelData

            x: modelData[0]
            y: modelData[1]
            width: modelData[2]
            height: modelData[3]
            color: Theme.border
        }
    }

    Repeater {
        model: scale.max + 1

        delegate: Item {
            id: tick

            required property int index

            y: 26 + index * scale.step

            Rectangle {
                x: 22
                width: 6
                height: 1
                color: Theme.border
            }
            Text {
                visible: tick.index === 1 || tick.index === Math.round(scale.max / 2) || tick.index === scale.max
                x: 18 - width
                y: -height / 2
                text: tick.index
                font.family: Theme.font
                font.pixelSize: Theme.fs(10)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }
}
