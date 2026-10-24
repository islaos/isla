// A live number in a fixed box: tabular digits, `chars` digit widths wide, so nothing beside it moves as it changes.
import QtQuick
import qs.services.state

// HANDOFF "Live text": the box is sized in digit widths (ch) of its own
// font, rounded up; `align` right for percentages and temperatures, left
// for rates. Empty text keeps the box (loading never shows a placeholder).
Text {
    id: live

    property real size: 13
    property bool bold: true
    property real chars: 4.2
    property int align: Text.AlignRight

    width: Math.ceil(digit.advanceWidth * chars)
    horizontalAlignment: align
    elide: Text.ElideNone
    font.family: Theme.font
    font.pixelSize: Theme.fs(size)
    font.weight: bold ? Font.Bold : Font.Normal
    font.features: {
        "tnum": 1
    }
    color: Theme.ink
    renderType: Theme.textRendering

    TextMetrics {
        id: digit

        font: live.font
        text: "0"
    }
}
