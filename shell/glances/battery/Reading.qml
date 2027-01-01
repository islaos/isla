// One device's reading: its glyph (accent, warning when low) and battery, faded while it sleeps.
import QtQuick
import qs.control.parts.battery
import qs.glances.parts
import qs.services.peripherals
import qs.services.state
import qs.ui

Row {
    id: reading

    required property var device
    property real glyphSize: 15
    // The number alone, where three would not fit; the glyph says charging.
    property bool compact: false
    readonly property bool low: device !== null && DeviceBattery.low(device)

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
        color: reading.low ? Theme.warning : reading.compact && reading.device?.charging ? Theme.success : Theme.accent
    }

    BatteryMark {
        anchors.verticalCenter: parent.verticalCenter
        visible: !reading.compact
        level: Math.max(0, reading.device?.percent ?? 0) / 100
        charging: reading.device?.charging ?? false
    }

    Label {
        anchors.verticalCenter: parent.verticalCenter
        visible: reading.compact
        size: 12
        bold: reading.low
        color: reading.low ? Theme.warning : Theme.ink
        text: Math.max(0, reading.device?.percent ?? 0) + "%"
    }
}
