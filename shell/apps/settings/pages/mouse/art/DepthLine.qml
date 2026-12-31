pragma ComponentBehavior: Bound

// One line across the click drawing with its label: solid accent for the click, dashed for the let go.
import QtQuick
import qs.services.state

Item {
    id: line

    property real at: 0
    property real step: 13
    property bool strong: false
    property bool raised: false
    property string text

    transform: Translate {
        y: 26 + line.at * line.step
    }

    Repeater {
        model: line.strong ? 1 : 10

        delegate: Rectangle {
            required property int index

            x: 28 + index * 6
            y: line.strong ? -1 : -0.5
            width: line.strong ? 60 : 3
            height: line.strong ? 2 : 1
            color: line.strong ? Theme.accent : Theme.inkDim
        }
    }

    Text {
        x: 93
        y: -height / 2 - (line.raised ? 10 : 0)
        text: line.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(11)
        font.weight: line.strong ? Font.Bold : Font.Normal
        color: line.strong ? Theme.accent : Theme.inkDim
        renderType: Theme.textRendering
    }
}
