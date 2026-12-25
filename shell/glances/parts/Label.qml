// Island text in the shell's font: ink, a pixel size, bold and tabular figures when asked.
import QtQuick
import qs.services.state

Text {
    property real size: 14
    property bool bold: false
    // Tabular figures, for counters that must not jitter.
    property bool tnum: false

    font.family: Theme.font
    font.pixelSize: Theme.fs(size)
    font.weight: bold ? Font.Bold : Font.Normal
    font.features: tnum ? {
        "tnum": 1
    } : {}
    color: Theme.ink
    renderType: Theme.textRendering
}
