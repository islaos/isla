// One meter of the system widget: its name, its bar and its number.
import QtQuick
import qs.glances.parts
import qs.services.state

Item {
    id: row

    // { name, share (0 to 1), value }.
    required property var meter

    height: 16

    Label {
        width: 34
        anchors.verticalCenter: parent.verticalCenter
        size: 11
        color: Theme.inkDim
        text: row.meter.name
    }

    Rectangle {
        x: 40
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 96
        height: 6
        radius: 3
        color: Theme.fill

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, row.meter.share))
            height: parent.height
            radius: 3
            color: Theme.accent
        }
    }

    Label {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        bold: true
        tnum: true
        text: row.meter.value
    }
}
