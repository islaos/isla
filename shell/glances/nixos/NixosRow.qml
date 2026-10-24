// The NixOS row in the pill: sync in the accent, "Switching" and its phase with the build counts; Switched or Switch failed once it ends.
import QtQuick
import qs.glances.kit
import qs.glances.parts
import qs.services.nixos
import qs.services.state
import qs.ui
import "words.js" as Words

// HANDOFF "Beyond Noctalia", NixOS status: 32 tall, padding 0 14, 8
// between. The done count is tabular in a box as wide as the expected
// count, so "building 9 of 63" and "building 41 of 63" are one width and
// the pill moves only when the phase changes (it springs then).
GlanceRow {
    id: row

    springSize: true
    implicitWidth: line.implicitWidth + 28
    implicitHeight: 32

    Row {
        id: line

        anchors.centerIn: parent
        spacing: 8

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
        }
        PhaseLine {
            anchors.verticalCenter: parent.verticalCenter
            size: 14
            visible: NixSwitch.running
        }
    }
}
