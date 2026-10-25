// The NixOS bubble: sync and the phase with its counts while a switch runs, then Switched or Switch failed; the nix glyph alone at rest.
import QtQuick
import qs.glances.parts
import qs.services.nixos
import qs.services.state
import qs.ui
import "words.js" as Words

// Also Home's hub tile, whose name and hubText (the last result) say the
// rest at rest.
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
            visible: NixSwitch.shown && !NixSwitch.running
        }
        PhaseLine {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            visible: NixSwitch.running
        }
    }
}
