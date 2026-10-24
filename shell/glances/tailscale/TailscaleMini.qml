// The Tailscale bubble: the vpn glyph and its peer count, the exit node in use, or its state.
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.services.tailscale
import qs.ui
import "words.js" as Words

// Also Home's hub tile. Watches tailscaled while it shows.
Item {
    id: mini

    implicitWidth: line.implicitWidth
    implicitHeight: 32

    TailscaleWatch {
        active: mini.visible
    }

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Tailscale.on ? Theme.accent : Theme.inkDim
            text: Theme.glyph.vpn
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            textFormat: Text.PlainText
            text: Words.mini(Tailscale)
        }
    }
}
