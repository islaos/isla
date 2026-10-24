// The pairing card's code: 36 px bold digits in two groups of three, letter spaced, tabular and centred, read out as a whole.
import QtQuick
import qs.services.state
import "../services/bluetooth/bluetooth.js" as Words

// HANDOFF "Slice 3": 36 b, letter spacing 0.08 em, centred, tabular, on a
// 40 px line under 8 px of air (48 tall); centred in its line as CSS's
// half leading places it (Heros sits 2 px lower in QML: the padding is 4,
// measured against the concept). Empty once the request is answered.
Text {
    id: code

    property string value

    height: 48
    topPadding: 4
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    text: Words.spaced(value)
    textFormat: Text.PlainText
    font.family: Theme.font
    font.pixelSize: Theme.fs(36)
    font.weight: Font.Bold
    font.letterSpacing: Theme.fs(36) * 0.08
    font.features: {
        "tnum": 1
    }
    color: Theme.ink
    renderType: Theme.textRendering

    Accessible.role: Accessible.StaticText
    Accessible.name: "Code " + value
}
