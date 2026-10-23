// The call card's head: the app's 40 px tile, the title over its state line, and the fold chevron.
import QtQuick
import qs.glances.call.parts
import qs.services.state

// Mock .x-head: at least 48 tall, padding 0 4, gap 12; title 16 bold,
// state 12.5 (13 here) in `subColor`.
Item {
    id: head

    property string icon
    property string title
    property string sub
    property color subColor: Theme.inkDim
    // The card came from the panel or the Control center: the chevron
    // reads where it goes back to.
    property bool back: false

    signal fold

    implicitHeight: 48
    height: 48

    AppTile {
        id: tile

        x: 4
        anchors.verticalCenter: parent.verticalCenter
        size: 40
        source: head.icon
    }

    Column {
        x: tile.x + tile.width + 12
        width: chevron.x - 12 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: head.title
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(16)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            width: parent.width
            text: head.sub
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.features: {
                "tnum": 1
            }
            color: head.subColor
            renderType: Theme.textRendering
        }
    }

    FoldButton {
        id: chevron

        x: parent.width - 4 - width
        anchors.verticalCenter: parent.verticalCenter
        back: head.back
        onClicked: head.fold()
    }
}
