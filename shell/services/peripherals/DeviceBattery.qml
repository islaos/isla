pragma Singleton

// The mice and headsets that report a battery, as the island shows them: mice first, the lowest, their glyphs and names.
import QtQuick
import Quickshell
import qs.services.state

// A device asleep keeps its last reading; one that left is gone.
Singleton {
    id: root

    readonly property var devices: Peripherals.mice.concat(Peripherals.headsets).filter(d => d.percent >= 0)
    readonly property var lowest: devices.reduce((low, d) => low === null || d.percent < low.percent ? d : low, null)

    function glyph(kind) {
        return kind === "mouse" ? Theme.glyph.mouse : Theme.glyph.headphones; // i18n: not text
    }

    function kindName(kind) {
        return kind === "mouse" ? qsTrId("glances.deviceBattery.mouse") : qsTrId("glances.deviceBattery.headset"); // i18n: not text
    }

    function low(d) {
        return !d.charging && d.percent <= LowBattery.threshold;
    }
}
