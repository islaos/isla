// A prompt's action button: its key hint and label, ghost, filled or in the accent by the provider's variant.
import QtQuick
import qs.glances.agents.parts
import qs.glances.parts
import qs.services.state

// 34 tall, radius 17, padding 0 14 0 8, the key hint 6 before the label
// (13 bold). `variant`: "primary" fills it with the accent (Allow once),
// "secondary" with the fill (Always allow), "danger" leaves it a ghost
// ringed by the line (Deny).
Rectangle {
    id: button

    property string text
    property string key
    property string variant: "secondary"
    property bool busy: false
    readonly property bool primary: variant === "primary"
    readonly property color ink: primary ? Theme.inkOnAccent : Theme.ink

    signal clicked

    implicitWidth: 8 + hint.width + 6 + label.implicitWidth + 14
    implicitHeight: 34
    radius: 17
    color: primary ? Theme.accent : variant === "danger" ? (mouse.containsMouse ? Theme.fill : "transparent") : (mouse.containsMouse ? Theme.fillHover : Theme.fill)
    border.width: variant === "danger" ? 1 : 0
    border.color: Theme.line
    opacity: busy ? 0.5 : 1
    scale: mouse.pressed ? 0.96 : 1

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: button.clicked()

    KeyHint {
        id: hint

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        key: button.key
        onFill: button.primary
        ink: button.primary ? Theme.inkOnAccent : Theme.inkDim
    }

    Label {
        id: label

        anchors.left: hint.right
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        bold: true
        color: button.ink
        text: button.text
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: !button.busy
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
