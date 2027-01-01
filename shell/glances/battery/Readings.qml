pragma ComponentBehavior: Bound

// Every device's reading side by side, as the pill row and the Home tile show them.
import QtQuick
import qs.services.peripherals

Row {
    id: readings

    property real glyphSize: 15
    property bool compact: false

    spacing: compact ? 10 : 14

    Repeater {
        // Ids, so a reading keeps its item (and animates) while its values change.
        model: DeviceBattery.devices.map(d => d.deviceId).join("\n").split("\n").filter(id => id !== "")

        delegate: Reading {
            required property string modelData

            device: DeviceBattery.devices.find(d => d.deviceId === modelData) ?? null
            glyphSize: readings.glyphSize
            compact: readings.compact
        }
    }
}
