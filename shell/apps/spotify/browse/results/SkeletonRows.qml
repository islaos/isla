pragma ComponentBehavior: Bound
// Loading placeholder: quiet pulsing rows in the shape of the real ones.
import QtQuick
import qs.services.state

Column {
    id: skeleton

    property int rowHeight: 46

    opacity: 0.6

    SequentialAnimation on opacity {
        running: skeleton.visible
        loops: Animation.Infinite

        NumberAnimation {
            to: 1
            duration: 700
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0.5
            duration: 700
            easing.type: Easing.InOutSine
        }
    }

    Repeater {
        model: 5

        delegate: Item {
            id: bone

            required property int index

            width: skeleton.width
            height: skeleton.rowHeight

            Rectangle {
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 34
                radius: 7
                color: Theme.fill
            }
            Rectangle {
                x: 54
                y: 13
                width: 120 + (bone.index * 47) % 110
                height: 9
                radius: 4.5
                color: Theme.fill
            }
            Rectangle {
                x: 54
                y: 27
                width: 70 + (bone.index * 31) % 60
                height: 7
                radius: 3.5
                color: Theme.fill
            }
        }
    }
}
