// The pick number of a picker tile, or an empty ring to click (over a picture: a dark disc with a white ring).
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: root

    required property real factor
    required property int order
    required property bool hasImage
    // Whether the tile is hovered, under the cursor or a media tile.
    required property bool lit
    // Over a picture the disc and its ring are these, in both modes.
    required property color shade
    required property color ring

    width: Math.round(22 * root.factor)
    height: width
    radius: width / 2
    color: root.order > 0 ? Theme.accent : (root.hasImage ? Qt.alpha(root.shade, 0.3) : Theme.fill)
    border.width: root.order > 0 ? Math.max(1, Math.round(2 * root.factor)) : Math.max(1, Math.round(1.5 * root.factor))
    border.color: root.order > 0 ? Theme.sheet : (root.hasImage ? Qt.alpha(root.ring, 0.85) : Theme.inkDim)
    opacity: root.order > 0 || root.lit ? 1 : 0

    Text {
        anchors.centerIn: parent
        visible: root.order > 0
        text: root.order
        font.family: Theme.font
        font.pixelSize: Theme.fs(Math.round(12 * root.factor))
        font.weight: Font.Bold
        color: Theme.inkOnAccent
        renderType: Theme.textRendering
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 120
        }
    }
}
