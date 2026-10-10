// The VPN bubble: the shield and the country it is on, or its state.
import QtQuick
import qs.glances.parts
import qs.services.vpn
import "words.js" as Words

Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        ShieldGlyph {
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: Words.short(Vpn)
        }
    }
}
