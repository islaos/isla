// A choice card with a radio mark, a bold name and what choosing it means.
import QtQuick
import qs.services.state
import qs.ui.motion

Rectangle {
    id: card

    property string title
    property string body
    property bool selected: false

    signal clicked

    implicitHeight: Math.max(92, words.implicitHeight + 28)
    radius: 14
    color: selected ? Theme.accentTint : Theme.fill
    border.width: selected ? 2 : 0
    border.color: Theme.accent

    HoverFill {
        color: Theme.fillHover
        under: Theme.fill
        radius: parent.radius
        on: mouse.containsMouse && !card.selected
    }

    Rectangle {
        id: radio

        x: 12
        y: 14
        width: 18
        height: 18
        radius: 9
        color: "transparent"
        border.width: 2
        border.color: card.selected ? Theme.accent : Theme.inkFaint

        Rectangle {
            anchors.centerIn: parent
            width: 8
            height: 8
            radius: 4
            color: Theme.accent
            visible: card.selected
        }
    }

    Column {
        id: words

        anchors.left: radio.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 13
        spacing: 3

        Text {
            text: card.title
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: card.body
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }
}
