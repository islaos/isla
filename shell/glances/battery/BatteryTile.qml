// Home's Device battery tile: "Battery" over every reading (Wide), or the lowest one (S).
import QtQuick
import qs.glances.parts
import qs.glances.parts.widget
import qs.services.peripherals
import qs.services.state

SizedWidget {
    smallForm: Component {
        TileStat {
            readonly property var device: DeviceBattery.lowest

            glyph: device ? DeviceBattery.glyph(device.kind) : ""
            glyphColor: device && DeviceBattery.low(device) ? Theme.warning : Theme.accent
            value: device ? device.percent + "%" : ""
            title: qsTrId("glances.batteryTile.battery")
        }
    }

    wideForm: Component {
        Item {
            Label {
                x: 12
                y: 9
                size: 12
                bold: true
                text: qsTrId("glances.batteryTile.battery")
            }

            Item {
                x: 12
                y: 26
                width: parent.width - 2 * x
                height: 32

                Readings {
                    anchors.verticalCenter: parent.verticalCenter
                    glyphSize: 14
                    compact: DeviceBattery.devices.length > 2
                    // A narrow grid shrinks the pair instead of cutting it.
                    transformOrigin: Item.Left
                    scale: Math.min(1, parent.width / Math.max(1, implicitWidth))
                }
            }
        }
    }
}
