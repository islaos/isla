// The screen recorder's bubble and hub tile: the 8 px danger dot and the elapsed time.
import QtQuick
import qs.services.state

// 32 tall, 6 between, as the call's bubble.
Item {
    implicitWidth: line.implicitWidth
    implicitHeight: 32

    Row {
        id: line

        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Theme.danger
        }
        Elapsed {
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
