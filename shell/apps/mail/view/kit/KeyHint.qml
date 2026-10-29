// Key caps and what they do (KeyHint { keys: ["1", "2", "3"]; text: "views" }), for the mail app's footer.
import QtQuick
import qs.services.state

Row {
    id: hint

    property var keys: []
    property string text

    spacing: 4

    Repeater {
        model: hint.keys

        KeyCap {
            required property string modelData

            anchors.verticalCenter: parent.verticalCenter
            key: modelData
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 2
        text: hint.text
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
