// A card's fold chevron: a 28 px round button on the fill with chevron_up in ink dim, closing the card.
import QtQuick
import qs.services.state
import qs.ui

Rectangle {
    id: fold

    signal clicked

    implicitWidth: 28
    implicitHeight: 28
    radius: 14
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill

    Accessible.role: Accessible.Button
    Accessible.name: "Recolher"

    Glyph {
        anchors.centerIn: parent
        size: 16
        color: Theme.inkDim
        text: LiveStyle.chevronUp
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fold.clicked()
    }
}
