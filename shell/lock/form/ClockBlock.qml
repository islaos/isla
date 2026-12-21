// The lock card's clock: the time at 96 px in a fixed box, the date under it and the weather line the island left for the lock.
import QtQuick
import qs.services.lock
import qs.services.state
import qs.services.system
import qs.ui

// HANDOFF "Slice 14": 96 px bold, letter spacing -0.035 em, line height
// 0.9, tabular digits in a 4.4 ch box (Live text), so nothing moves as the
// minute turns; the date `fs(15)` `inkDim` 8 below; the weather `fs(13)`
// `inkDim` with its glyph, 16 below, only when the island wrote it
// (LockFacts). The shared Clock turns on the minute; nothing else here
// ticks.
Column {
    id: block

    // The greeter shows the date only (nothing of the island's reaches it).
    property bool weather: true

    // The CSS line box (96 x 0.9) with the digits centred in it: the font's
    // own ascent and descent would leave twice the room above and below.
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.ceil(digit.advanceWidth * 4.4)
        height: Math.round(96 * 0.9)

        Text {
            // The digits' height above the baseline.
            readonly property real cap: -digit.tightBoundingRect.y

            width: parent.width
            y: (parent.height - cap) / 2 + cap - baselineOffset
            horizontalAlignment: Text.AlignHCenter
            text: Clock.time
            font: digit.font
            color: Theme.ink
            renderType: Theme.textRendering
        }

        TextMetrics {
            id: digit

            text: "0"
            font.family: Theme.font
            font.pixelSize: 96
            font.weight: Font.Bold
            font.letterSpacing: -0.035 * 96
            font.features: {
                "tnum": 1
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        topPadding: 8
        text: Clock.date
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        topPadding: 16
        spacing: 8
        visible: block.weather && LockFacts.weatherText !== ""

        Glyph {
            anchors.verticalCenter: weatherLine.verticalCenter
            size: 14
            color: Theme.inkDim
            text: LockFacts.weatherGlyph
        }
        Text {
            id: weatherLine

            text: LockFacts.weatherText
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
