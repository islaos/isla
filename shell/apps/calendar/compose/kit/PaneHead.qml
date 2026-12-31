// The 40 px head of a compose pane: a 30 px accent tile with the glyph, the title, and a close button.
import QtQuick
import qs.services.state
import qs.ui

Item {
    id: head

    property string title
    property string glyph

    signal close

    implicitHeight: 40

    Rectangle {
        id: tile

        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        radius: 10
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            text: head.glyph
            size: 17
            color: Theme.accent
        }
    }
    Text {
        anchors.left: tile.right
        anchors.leftMargin: 10
        anchors.right: closer.left
        anchors.verticalCenter: parent.verticalCenter
        text: head.title
        elide: Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fs(15)
        font.weight: Font.Bold
        color: Theme.ink
        renderType: Theme.textRendering
    }
    CircleButton {
        id: closer

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        diameter: 28
        dim: true
        glyph: Theme.glyph.close
        glyphSize: 15
        label: qsTrId("calendar.paneHead.close")
        onClicked: head.close()
    }
}
