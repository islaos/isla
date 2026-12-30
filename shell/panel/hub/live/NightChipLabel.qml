// The night-light chip's content: sunThermometer glyph and the warmth in kelvin, the digits in a 4 ch box so the chip keeps its width.
import QtQuick
import qs.services.display
import qs.services.state
import qs.ui

Row {
    id: label

    anchors.verticalCenter: parent.verticalCenter
    spacing: 8

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: 14
        color: Theme.warning
        text: Theme.glyph.sunThermometer
    }
    Row {
        anchors.verticalCenter: parent.verticalCenter

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.ceil(digit.advanceWidth * 4)
            horizontalAlignment: Text.AlignRight
            text: NightLight.warmth
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            font.features: {
                "tnum": 1
            }
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: " K" // i18n: not text
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
    }

    // One tabular digit at the chips' size, for the 4 ch box.
    TextMetrics {
        id: digit

        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        text: "0"
    }
}
