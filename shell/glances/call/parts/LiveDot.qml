// The live dot: 8 px in the success fill with a 3 px halo, or a faint dot once the call ended.
import QtQuick
import qs.services.state

Item {
    id: dot

    property bool on: true

    implicitWidth: 8
    implicitHeight: 8

    Rectangle {
        anchors.centerIn: parent
        visible: dot.on
        width: 14
        height: 14
        radius: 7
        color: Theme.successTint
    }

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: dot.on ? Theme.successFill : Theme.inkFaint
    }
}
