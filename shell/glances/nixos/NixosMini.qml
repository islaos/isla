// The NixOS bubble: sync and the phase with its counts while a switch runs, then Switched or Switch failed.
import QtQuick
import qs.glances.parts
import qs.services.nixos
import qs.services.state
import qs.ui
import "words.js" as Words

// Also Home's hub tile while the glance is live.
Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 6

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            size: 15
            color: Theme[Words.tone(NixSwitch)]
            text: Words.glyph(NixSwitch, Theme.glyph)
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            bold: true
            text: Words.title(NixSwitch)
            visible: !NixSwitch.running
        }
        PhaseLine {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            visible: NixSwitch.running
        }
    }
}
