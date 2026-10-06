pragma ComponentBehavior: Bound

// Loading placeholder rows (40 px: time, bar, title), pulsing quietly while the first sync runs.
import QtQuick
import qs.services.state

Column {
    id: skeleton

    property int rows: 4

    spacing: 6

    Repeater {
        model: skeleton.rows

        Item {
            id: row

            required property int index
            readonly property real pulse: pulser.value

            width: skeleton.width
            height: 40

            Rectangle {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 38
                height: 12
                radius: 6
                color: Theme.fillHover
                opacity: row.pulse
            }
            Rectangle {
                x: 58
                anchors.verticalCenter: parent.verticalCenter
                width: 4
                height: 22
                radius: 2
                color: Theme.fillHover
                opacity: row.pulse
            }
            Rectangle {
                x: 72
                anchors.verticalCenter: parent.verticalCenter
                width: (row.width - 82) * [0.72, 0.54, 0.64, 0.46, 0.6][row.index % 5]
                height: 12
                radius: 6
                color: Theme.fillHover
                opacity: row.pulse
            }

            QtObject {
                id: pulser

                property real value: 1

                property SequentialAnimation anim: SequentialAnimation {
                    running: !Theme.reducedMotion
                    loops: Animation.Infinite

                    PauseAnimation {
                        duration: row.index * 120
                    }
                    NumberAnimation {
                        target: pulser
                        property: "value"
                        to: 0.4
                        duration: 700
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        target: pulser
                        property: "value"
                        to: 1
                        duration: 700
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }
}
