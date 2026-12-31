// The Device battery bubble: the lowest device only.
import QtQuick
import qs.services.peripherals

Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Reading {
        id: line

        anchors.centerIn: parent
        device: DeviceBattery.lowest
    }
}
