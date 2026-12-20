pragma ComponentBehavior: Bound

// One key cap in the shortcut sheet, KeyHint's look; glyph caps use the icon font at 11 px.
import QtQuick
import qs.ui
import qs.services.state

Rectangle {
    id: cap

    required property var modelData

    width: Math.max(height, capLabel.implicitWidth + 10)
    height: 18
    radius: 5
    color: Theme.fillHover

    // The cap's lower lip.
    Rectangle {
        x: cap.radius
        width: cap.width - 2 * cap.radius
        y: cap.height - 1
        height: 1
        color: Theme.line
    }

    Text {
        id: capLabel

        anchors.centerIn: parent
        text: cap.modelData.text
        font.family: cap.modelData.glyph ? Theme.iconFont : Theme.font
        font.pixelSize: Theme.fs(11)
        font.weight: Font.Bold
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
