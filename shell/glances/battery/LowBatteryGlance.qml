// The low battery warning, a temporary glance ("lowbattery"); a click opens the Device battery card.
import QtQuick
import qs.glances.kit

// LowBattery (services/peripherals) pushes { key: "lowbattery:<id>", data:
// { device, kind, percent }, dwell: 8000 }.
GlanceDef {
    name: "lowbattery" // i18n: not text
    label: qsTrId("glances.lowBatteryGlance.lowBattery")
    glyph: String.fromCodePoint(0xF0083)
    bubbleable: false
    hideable: false
    available: false
    row: Component {
        LowBatteryRow {}
    }

    function activate(deck, entry) {
        deck.temps.open(entry.key, "glance", {
            key: "devicebattery",
            id: "devicebattery",
            kind: "glance",
            data: null
        });
        return true;
    }
}
