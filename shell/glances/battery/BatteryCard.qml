pragma ComponentBehavior: Bound

// The Device battery card: a row per device (name, state, battery) that opens its Settings page.
import QtQuick
import qs.control
import qs.control.parts
import qs.control.parts.battery
import qs.glances.kit
import qs.glances.parts
import qs.services.peripherals
import qs.services.state

GlanceCard {
    id: card

    readonly property var ids: DeviceBattery.listed.map(d => d.deviceId)

    function open(id) {
        const kind = Peripherals.device(id)?.kind;
        if (!kind)
            return;
        SettingsApp.open(card.screenName, kind);
        card.closeRequested();
    }

    function sub() {
        const kinds = ["mouse", "headset", "keyboard"].filter(kind => DeviceBattery.listed.some(d => d.kind === kind)); // i18n: not text
        if (kinds.length === 2 && !kinds.includes("keyboard"))
            return qsTrId("glances.batteryCard.mouseAndHeadset");
        return kinds.map(DeviceBattery.kindName).join(", ");
    }

    function stateLine(d) {
        if (!d.online)
            return qsTrId("glances.batteryCard.asleep");
        if (d.connection !== "" && !DeviceBattery.low(d))
            return DeviceBattery.connectionLine(d);
        if (d.charging)
            return qsTrId("glances.batteryCard.charging");
        return DeviceBattery.low(d) ? qsTrId("glances.batteryCard.low") : qsTrId("glances.batteryCard.connected");
    }

    implicitHeight: column.implicitHeight + 16 + 12
    focus: true
    Keys.onPressed: event => event.accepted = keys.handle(event)
    onShownChanged: {
        keys.current = "";
        if (shown)
            forceActiveFocus();
    }

    CardKeys {
        id: keys

        stops: (card.fromPanel ? ["back"] : []).concat(card.ids)
        onActivated: key => key === "back" ? card.closeRequested() : card.open(key)
    }

    Column {
        id: column

        x: 12
        y: 16
        width: card.width - 24
        spacing: 12

        Section {
            shown: card.shown
            delay: 60

            ControlHead {
                width: parent.width
                glyph: String.fromCodePoint(0xF0079)
                title: qsTrId("glances.batteryGlance.deviceBattery")
                sub: card.sub()
                back: card.fromPanel
                backLabel: card.backLabel
                focusIndex: keys.focusKey === "back" ? 0 : -1
                onBackRequested: card.closeRequested()
            }
        }

        Group {
            shown: card.shown
            delay: 100

            Repeater {
                model: card.ids.join("\n").split("\n").filter(id => id !== "")

                delegate: DeviceRow {
                    focused: keys.focusKey === deviceId
                    stateLine: device ? card.stateLine(device) : ""
                    onClicked: card.open(deviceId)
                }
            }
        }
    }
}
