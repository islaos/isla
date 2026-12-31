pragma ComponentBehavior: Bound

// The first group of the Mouse and Headset pages: the device's name and state with its battery, or what is said when none is found.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.control.parts.battery
import qs.control.states
import qs.services.state

// `device` is a Peripheral or null. A refused change says so under it.
Group {
    id: head

    property var device: null
    property string glyph

    function stateLine() {
        if (!device?.online)
            return qsTrId("settings.deviceHead.asleep");
        return device.charging ? qsTrId("settings.deviceHead.charging") : qsTrId("settings.deviceHead.connected");
    }

    InfoRow {
        visible: head.device !== null
        glyph: head.glyph
        title: head.device?.name ?? ""
        sub: head.stateLine()

        BatteryMark {
            visible: (head.device?.percent ?? -1) >= 0
            opacity: head.device?.online ? 1 : 0.45
            level: Math.max(0, head.device?.percent ?? 0) / 100
            charging: head.device?.charging ?? false
        }
    }

    ErrorLine {
        visible: head.device?.failed ?? false
        text: qsTrId("settings.deviceHead.didNotTakeTheChange")
    }

    EmptyNote {
        visible: head.device === null
        glyph: head.glyph
        title: qsTrId("settings.deviceHead.noDeviceFound")
        body: qsTrId("settings.deviceHead.connectOne")
    }
}
