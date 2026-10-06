// The in-call green dot (mock .cl-rec): 8 px with a halo breathing from 3 px at 0.25 to 4.5 px at 0.12, 2 s; still under reduced motion.
import QtQuick
import qs.services.state

Item {
    id: dot

    property real k: 0
    readonly property real t: Theme.reducedMotion ? 0 : k

    implicitWidth: 8
    implicitHeight: 8

    SequentialAnimation on k {
        running: dot.visible && !Theme.reducedMotion
        loops: Animation.Infinite

        NumberAnimation {
            from: 0
            to: 1
            duration: 1000
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0
            duration: 1000
            easing.type: Easing.InOutSine
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 8 + 2 * (3 + 1.5 * dot.t)
        height: width
        radius: width / 2
        color: Qt.alpha(Theme.success, 0.25 - 0.13 * dot.t)
    }
    Rectangle {
        anchors.fill: parent
        radius: 4
        color: Theme.success
    }
}
