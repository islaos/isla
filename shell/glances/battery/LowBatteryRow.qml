// The low battery warning in the pill: which device, its charge, "Charge it soon" and the ring of its 8 s.
import QtQuick
import qs.glances.notification
import qs.glances.parts
import qs.services.peripherals
import qs.services.state
import qs.ui

TempRow {
    id: row

    readonly property var info: entry?.data ?? ({})
    readonly property var device: Peripherals.device(info.device ?? "")
    readonly property int percent: device && device.percent >= 0 ? device.percent : info.percent ?? 0
    readonly property string said: {
        switch (info.kind) {
        case "mouse":
            return qsTrId("glances.lowBatteryRow.mouseBattery");
        case "keyboard":
            return qsTrId("glances.lowBatteryRow.keyboardBattery");
        }
        return qsTrId("glances.lowBatteryRow.headsetBattery");
    }
    // Content reveals inside the growing pill, and leaves first.
    property bool arrived: false
    readonly property bool leaving: temps !== null && temps.leaving[key] !== undefined

    implicitWidth: 20 + line.implicitWidth + 16
    Component.onCompleted: arrived = true

    Reveal {
        anchors.fill: parent
        shown: row.arrived && !row.leaving
        delay: 60
        fromScale: 1

        Row {
            id: line

            x: 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 18
                color: Theme.warning
                text: String.fromCodePoint(0xF0083)
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                bold: true
                text: row.said.arg(row.percent)
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                size: 12
                color: Theme.inkDim
                text: qsTrId("glances.lowBatteryRow.chargeItSoon")
            }
            Item {
                width: 4
                height: 1
            }
            LifeRing {
                anchors.verticalCenter: parent.verticalCenter
                value: row.remaining
                drainMs: row.drainMs
            }
        }
    }
}
