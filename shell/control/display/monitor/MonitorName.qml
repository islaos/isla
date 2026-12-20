// A monitor's heading above its brightness slider: its name in bold and its mode on the same line, dim.
import QtQuick
import qs.services.state

// The concept's Display page: the name (13 bold) and the mode (12 dim) share
// a baseline, 8 apart, from x 48 (over the slider's track), 8 below the last
// row. The line says why instead when the monitor does not answer.
Row {
    id: heading

    property string title
    property string sub

    x: 48
    topPadding: 8
    spacing: 8
    width: parent ? parent.width - x - 12 : 0

    Text {
        id: name

        anchors.baseline: mode.baseline
        text: heading.title
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }

    Text {
        id: mode

        width: heading.width - name.width - heading.spacing
        elide: Text.ElideRight
        text: heading.sub
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
