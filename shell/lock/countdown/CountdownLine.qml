// The countdown's title: "{Action} in {n} s" 15 bold, the number in a 2 ch tabular box so it does not shift as it ticks.
import QtQuick
import qs.services.state

Row {
    id: row

    property string action: ""
    property int seconds: 0

    Text {
        text: row.action + " in "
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
        text: " s"
        font: digits.font
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
