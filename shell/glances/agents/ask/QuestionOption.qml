pragma ComponentBehavior: Bound

// One option row of a question prompt: its key hint, label and description.
import QtQuick
import qs.glances.agents.parts
import qs.glances.parts
import qs.services.state

// Raised pill (radius 14, at least 40 high); tinted when picked, lighter
// on hover. A click asks the question body to pick it.
Rectangle {
    id: option

    required property var modelData
    required property int index
    property bool on: false
    property bool busy: false

    signal clicked

    height: Math.max(40, words.implicitHeight + 16)
    radius: 14
    color: on ? Theme.accentTint : hover.containsMouse ? Theme.raisedHigh : Theme.raised

    KeyHint {
        id: hint

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        key: String(option.index + 1)
    }

    Column {
        id: words

        x: hint.x + hint.width + 10
        width: option.width - x - 12
        anchors.verticalCenter: parent.verticalCenter

        Label {
            width: parent.width
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            bold: option.on
            text: option.modelData.label
        }
        Label {
            width: parent.width
            visible: text !== ""
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            size: 12
            color: Theme.inkDim
            text: option.modelData.description
        }
    }

    MouseArea {
        id: hover

        anchors.fill: parent
        hoverEnabled: true
        enabled: !option.busy
        cursorShape: Qt.PointingHandCursor
        onClicked: option.clicked()
    }
}
