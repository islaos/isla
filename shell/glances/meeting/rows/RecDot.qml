// The in-call green dot (mock .cl-rec): 8 px with a halo breathing from 3 px at 0.25 to 4.5 px at 0.12, 2 s; still under reduced motion.
import QtQuick
import qs.services.state

// The breath animates the halo's margins and opacity (alpha 0.25 times
// 1 to 0.48) directly, so no script runs per frame for the whole call.
Item {
    id: dot

    implicitWidth: 8
    implicitHeight: 8

    Item {
        anchors.centerIn: parent
        width: 8
        height: 8

        Rectangle {
            id: halo

            anchors.fill: parent
            // Qt clamps a radius to half the smaller side: a circle at any size.
            radius: 1000
            anchors.margins: -3
            color: Qt.alpha(Theme.success, 0.25)
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: 4
        color: Theme.success
    }

    SequentialAnimation {
        running: dot.visible && !Theme.reducedMotion
        loops: Animation.Infinite
        onStopped: {
            halo.anchors.margins = -3;
            halo.opacity = 1;
        }

        ParallelAnimation {
            NumberAnimation {
                target: halo
                property: "anchors.margins"
                from: -3
                to: -4.5
                duration: 1000
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: halo
                property: "opacity"
                from: 1
                to: 0.48
                duration: 1000
                easing.type: Easing.InOutSine
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: halo
                property: "anchors.margins"
                to: -3
                duration: 1000
                easing.type: Easing.InOutSine
            }
            NumberAnimation {
                target: halo
                property: "opacity"
                to: 1
                duration: 1000
                easing.type: Easing.InOutSine
            }
        }
    }
}
