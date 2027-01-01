pragma ComponentBehavior: Bound

// A device in the battery card: its name and state, its battery and a chevron.
import QtQuick
import qs.control.parts
import qs.control.parts.battery
import qs.services.peripherals
import qs.services.state

ListRow {
    id: row

    required property string modelData
    readonly property string deviceId: modelData
    readonly property var device: DeviceBattery.listed.find(d => d.deviceId === deviceId) ?? null
    readonly property bool low: device !== null && DeviceBattery.low(device)
    property string stateLine

    glyph: device ? DeviceBattery.glyph(device.kind) : ""
    glyphColor: low ? Theme.warning : Theme.ink
    title: device?.name ?? ""
    sub: stateLine
    subColor: low ? Theme.warning : Theme.inkDim
    trail: Theme.glyph.chevronRight
    trailing: Component {
        BatteryMark {
            visible: (row.device?.percent ?? -1) >= 0
            opacity: row.device?.online ? 1 : 0.45
            level: Math.max(0, row.device?.percent ?? 0) / 100
            charging: row.device?.charging ?? false
        }
    }
}
