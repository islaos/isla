// The Device battery glance: the mouse's, headset's and keyboard's charge in the pill, a bubble, a Home tile and a card.
import QtQuick
import qs.glances.kit
import qs.services.peripherals
import qs.services.state

// Shown while a device reports a battery; Home only until put in the pill.
GlanceDef {
    name: "devicebattery" // i18n: not text
    label: qsTrId("glances.batteryGlance.deviceBattery")
    glyph: String.fromCodePoint(0xF0079)
    available: DeviceBattery.devices.length > 0
    row: Component {
        BatteryRow {}
    }
    mini: Component {
        BatteryMini {}
    }
    card: Component {
        BatteryCard {}
    }
    widget: Component {
        BatteryTile {}
    }
    // Starts the low battery watch with the island.
    readonly property int lowAt: LowBattery.threshold

    function menuHead(entry) {
        const d = DeviceBattery.lowest;
        return {
            glyph: d ? DeviceBattery.glyph(d.kind) : glyph,
            text: d ? DeviceBattery.kindName(d.kind) + " " : label,
            bold: d ? d.percent + "%" : ""
        };
    }

    function settingsLabel(kind) {
        if (kind === "keyboard")
            return qsTrId("glances.batteryGlance.keyboardSettings");
        return kind === "mouse" ? qsTrId("glances.batteryGlance.mouseSettings") : qsTrId("glances.batteryGlance.headsetSettings"); // i18n: not text
    }

    function actions(entry) {
        const kinds = ["mouse", "headset", "keyboard"].filter(kind => DeviceBattery.devices.some(d => d.kind === kind)); // i18n: not text
        return kinds.map(kind => ({
                    label: settingsLabel(kind),
                    glyph: DeviceBattery.glyph(kind),
                    run: deck => SettingsApp.open(deck.screenName, kind)
                }));
    }
}
