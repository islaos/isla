// The Tailscale row in the pill: the vpn glyph in the accent, "Tailscale" and its exit node and peers, or its state.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.state
import qs.services.tailscale
import qs.ui
import "words.js" as Words

// HANDOFF "Beyond Noctalia", Tailscale glance: 32 tall, padding 0 14, 8
// between, like the VPN row. The line changes in place ("exit node off, 4
// peers", "Off"), so the pill springs to the new width. Watches tailscaled
// while the row is on screen.
GlanceRow {
    id: row

    springSize: true
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    TailscaleWatch {
        active: row.visible
    }

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Tailscale.on ? Theme.accent : Theme.inkDim
            text: Theme.glyph.vpn
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: "Tailscale" // i18n: not text
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.inkDim
            textFormat: Text.PlainText
            text: Words.short(Tailscale)
            visible: text !== ""
        }
    }
}
