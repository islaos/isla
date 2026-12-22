// The VPN row in the pill: the shield, "VPN" and the country it is on, or its state.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.state
import qs.services.vpn
import "words.js" as Words

// 32 tall, padding 0 14, 8 between, like the Weather row. The word changes
// in place (Off, Connecting, Brazil), so the pill springs to the new width.
GlanceRow {
    springSize: true
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

        ShieldGlyph {
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: "VPN" // i18n: not text
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            color: Vpn.on ? Theme.ink : Theme.inkDim
            text: Words.short(Vpn)
        }
    }
}
