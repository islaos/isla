pragma ComponentBehavior: Bound

// The resolved receipt of an ask card: a check or cross and its text ("Allowed", "Denied in Paseo").
import QtQuick
import qs.glances.parts
import qs.services.state
import qs.ui

// Centered in the 220 x 40 receipt pill, revealed after the body folds.
Reveal {
    id: root

    property var receipt: null

    anchors.fill: parent
    shown: false
    delay: 80

    Row {
        anchors.centerIn: parent
        spacing: 8

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 16
            color: root.receipt && root.receipt.outcome === "denied" ? Theme.attention : Theme.success
            text: root.receipt && root.receipt.outcome === "denied" ? Theme.glyph.close : Theme.glyph.check
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: root.receipt ? root.receipt.text : ""
        }
    }
}
