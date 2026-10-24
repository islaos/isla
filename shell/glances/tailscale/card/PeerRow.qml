// One peer in the Tailscale card: a dot that is green while it is online, its name, and its system and address, or Offline.
import QtQuick
import qs.services.state
import "../words.js" as Words

// 40 tall, the 8 px dot centred in the rows' 24 px glyph slot so the name
// starts at 48 like every row; a static line (no hover: nothing to pick).
// Names come from the tailnet, so they show as plain text.
Item {
    id: row

    required property var peer

    width: parent ? parent.width : 0
    implicitHeight: 40

    Accessible.role: Accessible.StaticText
    Accessible.name: row.peer.name + ", " + Words.peerLine(row.peer)

    Rectangle {
        x: 20
        anchors.verticalCenter: parent.verticalCenter
        width: 8
        height: 8
        radius: 4
        color: row.peer.online ? Theme.success : Theme.inkFaint
    }

    Text {
        x: 48
        anchors.verticalCenter: parent.verticalCenter
        width: line.x - 12 - x
        elide: Text.ElideRight
        text: row.peer.name
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        color: row.peer.online ? Theme.ink : Theme.inkDim
        renderType: Theme.textRendering
    }

    Text {
        id: line

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, row.width * 0.5)
        elide: Text.ElideLeft
        horizontalAlignment: Text.AlignRight
        text: Words.peerLine(row.peer)
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.features: {
            "tnum": 1
        }
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
