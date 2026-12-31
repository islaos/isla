// The indeterminate loading bar: a 4 px track on the fill with a third of it in the accent sliding across, still under reduced motion.
import QtQuick
import qs.services.state

// HANDOFF "States", loading: track `fill`, radius 2, a 34% segment in
// `accent` sliding from its own width left of the track to past its end,
// 1.1 s OutCubic, again and again. A QML animation (no script per frame)
// that runs only while the bar is visible; under reduced motion the
// segment rests at the start.
Rectangle {
    id: bar

    // What it waits for, for screen readers ("Connecting", "Scanning").
    property string label: qsTrId("control.loadingBar.connecting")

    implicitHeight: 4
    radius: 2
    color: Theme.fill
    clip: true

    Accessible.role: Accessible.ProgressBar
    Accessible.name: label

    Rectangle {
        id: segment

        width: bar.width * 0.34
        height: bar.height
        radius: 2
        color: Theme.accent

        NumberAnimation on x {
            from: -segment.width
            to: segment.width * 3
            duration: 1100
            easing.type: Easing.OutCubic
            loops: Animation.Infinite
            running: bar.visible && !Theme.reducedMotion
        }
    }
}
