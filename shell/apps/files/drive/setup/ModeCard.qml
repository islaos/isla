// A choice card: a radio mark and a bold name, under them what choosing it means, or why it cannot be chosen.
import QtQuick
import qs.services.state
import qs.ui.motion

// The words run under the radio and the name, across the whole card, so
// three cards fit side by side.
Rectangle {
    id: card

    property string title
    property string body
    property bool selected: false
    // Off: dimmed, takes no click, and `hint` (why) shows instead of `body`.
    property bool available: true
    property string hint: ""

    signal clicked

    implicitHeight: Math.max(92, words.y + words.implicitHeight + 10)
    radius: 14
    color: selected ? Theme.accentTint : Theme.fill
    border.width: selected ? 2 : 0
    border.color: Theme.accent

    HoverFill {
        color: Theme.fillHover
        under: Theme.fill
        radius: parent.radius
        on: mouse.containsMouse && !card.selected && card.available
    }

    Rectangle {
        id: radio

        x: 12
        y: 10
        width: 18
        height: 18
        radius: 9
        color: "transparent"
        border.width: 2
        border.color: card.selected ? Theme.accent : Theme.inkFaint
        opacity: card.available ? 1 : 0.5

        Rectangle {
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: Theme.accent
            visible: card.selected
        }
    }

    Text {
        anchors.left: radio.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: radio.verticalCenter
        text: card.title
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(14)
        font.weight: Font.Bold
        color: card.available ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }

    Text {
        id: words

        x: 12
        y: radio.y + radio.height + 5
        width: card.width - 24
        text: card.available || card.hint === "" ? card.body : card.hint
        wrapMode: Text.Wrap
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: card.available ? Theme.inkDim : Theme.warning
        renderType: Theme.textRendering
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: card.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }
}
