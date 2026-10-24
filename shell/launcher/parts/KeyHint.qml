// A launcher footer's key hints: keycaps each followed by what the key does ("Enter pastes, Shift+Enter copies only").
import QtQuick
import qs.services.state

// HANDOFF "Keycap": padding 4 8, radius 8, `fill`, 11 bold ink dim; the
// words after it 12 ink dim. `keys` is [[key, words], ...].
Row {
    id: hint

    property var keys: []

    spacing: 8

    Repeater {
        model: hint.keys

        Row {
            id: pair

            required property var modelData

            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            spacing: 4

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: cap.implicitWidth + 16
                height: cap.implicitHeight + 8
                radius: 8
                color: Theme.fill

                Text {
                    id: cap

                    anchors.centerIn: parent
                    text: pair.modelData[0]
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(11)
                    font.weight: Font.Bold
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: pair.modelData[1]
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }
}
