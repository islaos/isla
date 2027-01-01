pragma Singleton

// The mice, headsets and keyboards that report a battery, as the island shows them: mice first, the lowest, their glyphs and names.
import QtQuick
import Quickshell
import qs.services.state

// A device asleep keeps its last reading; one that left is gone.
Singleton {
    id: root

    readonly property var devices: listed.filter(d => d.percent >= 0)
    // And a keyboard whose connection does not tell its battery.
    readonly property var listed: Peripherals.mice.concat(Peripherals.headsets).filter(d => d.percent >= 0).concat(Peripherals.keyboards)
    readonly property var lowest: devices.reduce((low, d) => low === null || d.percent < low.percent ? d : low, null)

    function glyph(kind) {
        return kind === "mouse" ? Theme.glyph.mouse : kind === "keyboard" ? Theme.glyph.keyboard : Theme.glyph.headphones; // i18n: not text
    }

    function kindName(kind) {
        if (kind === "keyboard")
            return qsTrId("glances.deviceBattery.keyboard");
        return kind === "mouse" ? qsTrId("glances.deviceBattery.mouse") : qsTrId("glances.deviceBattery.headset"); // i18n: not text
    }

    // How a keyboard is connected; "" for a device that does not say.
    function connectionLine(d) {
        switch (d?.connection) {
        case "cable":
            return qsTrId("glances.deviceBattery.byCable");
        case "bluetooth":
            return qsTrId("glances.deviceBattery.byBluetooth");
        case "receiver":
            return qsTrId("glances.deviceBattery.byReceiver");
        }
        return "";
    }

    function low(d) {
        return !d.charging && d.percent >= 0 && d.percent <= LowBattery.threshold;
    }
}
