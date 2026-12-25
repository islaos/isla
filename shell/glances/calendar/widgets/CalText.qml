// Calendar text in the shell's font at the mock's pixel size (half pixels included), scaled by the text size setting.
import QtQuick
import qs.services.state

// `size` is the mock's CSS px (13.5 included): set as a point size through
// Theme.pt so half pixels survive and the text setting scales it. Ink,
// bold and tabular figures when asked.
Text {
    property real size: 14
    property bool bold: false
    // Tabular figures, for counters that must not jitter.
    property bool tnum: false

    font.family: Theme.font
    font.pointSize: Theme.pt(size)
    font.weight: bold ? Font.Bold : Font.Normal
    font.features: tnum ? {
        "tnum": 1
    } : {}
    color: Theme.ink
    renderType: Theme.textRendering
}
