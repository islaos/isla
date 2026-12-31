// A small accent text link inside a group, with the keyboard ring.
import QtQuick
import qs.control.parts
import qs.services.state

Item {
    id: link

    property string text
    property bool focused: false

    signal clicked

    x: 8
    width: label.implicitWidth + 8
    height: label.implicitHeight + 12

    Accessible.role: Accessible.Link
    Accessible.name: text
    Accessible.onPressAction: link.clicked()

    Text {
        id: label

        x: 4
        y: 2
        text: link.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        font.underline: area.containsMouse
        color: Theme.accent
        renderType: Theme.textRendering
    }

    Ring {
        shown: link.focused
        cornerRadius: 8
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: link.clicked()
    }
}
