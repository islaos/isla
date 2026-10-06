pragma ComponentBehavior: Bound
// Footer key hint for the picker: key caps, then what they do.
import QtQuick
import qs.services.state

// A footer key hint: the keys as small caps, then what they do.
Row {
    id: hint

    property var keys: []
    property string label
    property real factor: 1

    spacing: Math.round(6 * factor)

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(3 * hint.factor)

        Repeater {
            model: hint.keys

            Rectangle {
                required property string modelData

                width: keyLabel.implicitWidth + Math.round(12 * hint.factor)
                height: keyLabel.implicitHeight + Math.round(6 * hint.factor)
                radius: Math.round(6 * hint.factor)
                color: Theme.fill

                Text {
                    id: keyLabel

                    anchors.centerIn: parent
                    text: parent.modelData
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(Math.round(11 * hint.factor))
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: hint.label
        font.family: Theme.font
        font.pixelSize: Theme.fs(Math.round(12 * hint.factor))
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
