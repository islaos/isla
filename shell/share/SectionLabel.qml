// A share picker section heading (Screens, Windows, Region) that reveals with its section.
import QtQuick
import qs.services.state
import qs.ui

Reveal {
    property alias text: label.text

    x: 22
    width: 716
    height: 18.1
    fromScale: 0.97

    Text {
        id: label

        anchors.fill: parent
        verticalAlignment: Text.AlignVCenter
        font.family: Theme.font
        // 12.5 px: pixelSize takes whole pixels, points at 96 dpi do not.
        font.pointSize: Theme.pt(12.5)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
