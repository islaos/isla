// Capture's hint under the bar while it waits for a region or a window: "Drag a region or click for the whole screen" (or "Click a window") with the Esc key, gone once a drag starts.
import QtQuick
import qs.services.state

// 32 high, radius 16, on the sheet with the island's shadow colour as a
// hairline; the key chip 20 high, radius 6, on the fill. Centred under
// the island's 52 px bar, 8 below it.
Rectangle {
    id: hint

    property string text

    x: Math.round((parent.width - width) / 2)
    y: 60
    width: line.implicitWidth + 32
    height: 32
    radius: 16
    color: Theme.sheet
    border.width: 1
    border.color: Theme.line

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: hint.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: esc.implicitWidth + 12
            height: 20
            radius: 6
            color: Theme.fill

            Text {
                id: esc

                anchors.centerIn: parent
                text: "Esc" // i18n: not text
                font.family: Theme.font
                font.pixelSize: Theme.fs(11)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
