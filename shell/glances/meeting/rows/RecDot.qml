// The in-call green dot (mock .cl-rec): 8 px with a halo breathing from 3 px at 0.25 to 4.5 px at 0.12, 2 s; still under reduced motion.
import QtQuick
import qs.services.state
import qs.ui.wave

// The breath animates the halo's margins and opacity (alpha 0.25 times
// 1 to 0.48) directly, on this window's frames only (WaveLoop), so the
// whole call runs no script per frame and wakes no other window.
Item {
    id: dot

    readonly property bool breathing: visible && !Theme.reducedMotion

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
            color: Qt.alpha(Theme.success, 0.25)
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: 4
        color: Theme.success
    }

    WaveLoop {
        target: halo
        prop: "anchors.margins"
        keys: [-3, -4.5, -3]
        durations: [1000, 1000]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: -3
        running: dot.breathing
    }
    WaveLoop {
        target: halo
        prop: "opacity"
        keys: [1, 0.48, 1]
        durations: [1000, 1000]
        easings: [Easing.InOutSine, Easing.InOutSine]
        rest: 1
        running: dot.breathing
    }
}
