// The countdown's title: "{Action} in {n} s" 15 bold, the number in a 2 ch tabular box so it does not shift as it ticks.
import QtQuick
import qs.services.state

Row {
    id: row

    // "Restart in %1 s": the seconds stand in a box of their own between its two halves.
    property string sentence: "%1"
    readonly property var halves: sentence.split("%1")
    property int seconds: 0

    Text {
        text: row.halves[0]
        font: digits.font
        color: Theme.ink
        renderType: Theme.textRendering
    }
    Text {
        width: Math.ceil(digits.advanceWidth * 2)
        horizontalAlignment: Text.AlignRight
        text: row.seconds
        font: digits.font
        color: Theme.ink
        renderType: Theme.textRendering

        TextMetrics {
            id: digits

            text: "0"
            font.family: Theme.font
            font.pixelSize: 15
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
        }
    }
    Text {
        text: row.halves[1] ?? ""
        font: digits.font
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
