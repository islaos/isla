// The countdown's heading: "{Action} in {n} s" with the number in a tabular box, and the line under it.
import QtQuick
import qs.services.state
import qs.ui

Reveal {
    id: heading

    // The action's words (Words.action) and the seconds left.
    property var words: ({})
    readonly property var halves: (words.countdown ?? "%1").split("%1")
    property int secondsLeft: 0

    height: line.y + line.implicitHeight
    fromScale: 0.96

    Row {
        id: title

        anchors.horizontalCenter: parent.horizontalCenter

        Word {
            text: heading.halves[0]
        }
        Word {
            width: Math.ceil(digits.advanceWidth * 2)
            horizontalAlignment: Text.AlignRight
            text: heading.secondsLeft
            font: digits.font

            TextMetrics {
                id: digits

                text: "0"
                font.family: Theme.font
                font.pixelSize: 18
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
            }
        }
        Word {
            text: heading.halves[1] ?? ""
        }
    }

    Text {
        id: line

        y: title.height + 8
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: heading.words.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    // One piece of the heading: 18 bold ink.
    component Word: Text {
        font.family: Theme.font
        font.pixelSize: 18
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
}
