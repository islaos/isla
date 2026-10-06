// The ringing call's temporary glance row: app tile, who and where, Recusar and Atender (64 tall, 420 wide).
import QtQuick
import qs.apps.slack
import qs.glances.call.parts
import qs.glances.kit
import qs.services.state

// SPEC 5, Chamada tocando: 64 tall, radius 32, at least 420 wide, padding
// 0 12 0 14, gap 12: the app tile 36, the caller (15 bold) over where
// (12.5 dim), then two 40 px buttons 10 apart: Recusar (red) and Atender
// (green, breathing). No time ring: it never leaves by time.
GlanceRow {
    id: row

    implicitWidth: Math.max(420, 14 + tile.width + 12 + Math.max(who.implicitWidth, where.implicitWidth) + 12 + 10 + buttons.width + 12)
    implicitHeight: 64

    AppTile {
        id: tile

        x: 14
        anchors.verticalCenter: parent.verticalCenter
        source: Calls.icon
    }

    Column {
        x: tile.x + tile.width + 12
        width: buttons.x - 22 - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            id: who

            width: parent.width
            text: Calls.caller
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(15)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Text {
            id: where

            width: parent.width
            text: Calls.inviteWhere
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    Row {
        id: buttons

        x: row.width - 12 - width
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        RingButton {
            face: Theme.danger
            glyph: LiveStyle.hangup
            label: "Recusar"
            onClicked: SlackCalls.action("decline")
        }
        RingButton {
            face: LiveStyle.ok
            glyph: LiveStyle.phone
            label: "Atender"
            breathing: true
            onClicked: SlackCalls.action("join")
        }
    }
}
