// One device's reading: its glyph (accent, warning when low) and battery, faded while it sleeps.
import QtQuick
import qs.control.parts.battery
import qs.services.peripherals
import qs.services.state
import qs.ui

Row {
    id: reading

    required property var device
    property real glyphSize: 15

    spacing: 6
    opacity: device?.online ? 1 : 0.45

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.reducedMotion ? 120 : 420
            easing.type: Easing.OutCubic
        }
    }

    Glyph {
        anchors.verticalCenter: parent.verticalCenter
        size: reading.glyphSize
        text: reading.device ? DeviceBattery.glyph(reading.device.kind) : ""
        color: reading.device && DeviceBattery.low(reading.device) ? Theme.warning : Theme.accent
    }

    BatteryMark {
        anchors.verticalCenter: parent.verticalCenter
        level: Math.max(0, reading.device?.percent ?? 0) / 100
        charging: reading.device?.charging ?? false
    }
}
