// A card's fold chevron: a 28 px round button on the fill with chevron_up in ink dim, closing the card; chevron_left, read as where it goes back to, with `back`.
import QtQuick
import qs.services.state
import qs.ui
import "../../kit/back-label.js" as BackLabel

Rectangle {
    id: fold

    // The card came from the panel: closing goes back there.
    property bool back: false

    signal clicked

    implicitWidth: 28
    implicitHeight: 28
    radius: 14
    color: mouse.containsMouse ? Theme.fillHover : Theme.fill

    Accessible.role: Accessible.Button
    Accessible.name: fold.back ? BackLabel.of(fold) : qsTrId("glances.foldButton.close")

    Glyph {
        anchors.centerIn: parent
        size: 16
        color: Theme.inkDim
        // nf-md-chevron_left, or chevron_up
        text: fold.back ? String.fromCodePoint(0xF0141) : LiveStyle.chevronUp
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fold.clicked()
    }
}
