// The head's left side: the kind's icon 40 round on `accentTint`, then the name 15 bold (elided in the middle) over the position 12 dim.
import QtQuick
import qs.apps.viewer
import qs.services.state
import qs.ui

Row {
    id: who

    property real limit: 0

    x: 4
    height: parent.height
    spacing: 12

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        radius: 20
        color: Theme.accentTint

        Glyph {
            anchors.centerIn: parent
            size: 20
            color: Theme.accent
            text: Viewer.video ? Theme.glyph.filmstrip : Theme.glyph.image
        }
    }
    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, who.limit)
        spacing: 4

        Text {
            width: parent.width
            text: Viewer.entry?.name ?? ""
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Text {
            width: parent.width
            text: Viewer.position
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.features: {
                "tnum": 1
            }
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
