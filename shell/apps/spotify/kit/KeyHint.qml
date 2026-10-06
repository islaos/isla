pragma ComponentBehavior: Bound

// Key caps for Spotify's key hints (Alt held), the shortcut sheet and row Enter hints.
import QtQuick
import qs.services.state

// One cap per entry of `keys` ("Ctrl", "Y", "\u23ce"...), 18 px tall
// (16 when `small`), side by side.
Row {
    id: hint

    property var keys: []
    property bool small: false

    spacing: 3

    Repeater {
        model: hint.keys

        delegate: Rectangle {
            required property string modelData

            width: Math.max(height, label.implicitWidth + 10)
            height: hint.small ? 16 : 18
            radius: 5
            color: Theme.fill

            // The cap's lower lip.
            Rectangle {
                x: parent.radius
                width: parent.width - 2 * parent.radius
                y: parent.height - 1
                height: 1
                color: Qt.alpha(Theme.ink, 0.12)
            }

            Text {
                id: label

                anchors.centerIn: parent
                text: parent.modelData
                font.family: Theme.font
                font.pixelSize: Theme.fs(hint.small ? 10 : 11)
                font.weight: Font.Bold
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
