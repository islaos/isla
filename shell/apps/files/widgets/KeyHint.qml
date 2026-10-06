// Key caps and what they do, for the Desk's footers.
import QtQuick
import qs.services.state

// Key caps and what they do, for the Desk's footers: KeyHint { keys:
// ["Ctrl", "L"]; text: "Type a path" }.
Row {
    id: hint

    property var keys: []
    property string text

    spacing: 6

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Repeater {
            model: hint.keys

            Rectangle {
                required property string modelData

                width: cap.implicitWidth + 10
                height: 18
                radius: 5
                color: Theme.fill

                Text {
                    id: cap

                    anchors.centerIn: parent
                    text: parent.modelData
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(10)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: hint.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
