pragma ComponentBehavior: Bound

// The reports of 8 ms as ticks: more of them, closer together, as the rate goes up.
import QtQuick
import qs.services.state
import qs.ui

// One spring on the count's logarithm, so ticks slide to their places
// and the extra ones fade. A scan line crosses in 2 s while `gate` runs.
Column {
    id: strip

    property int rate: 1000
    required property var gate
    // Reports in 8 ms, 1 to 64.
    readonly property real count: Math.pow(2, travel.value)

    x: 12
    width: parent ? parent.width - 24 : 0
    spacing: 2

    Spring {
        id: travel

        target: Math.log2(Math.max(1, strip.rate / 125))
        response: 0.36
        dampingFraction: 0.8
        epsilon: 0.001
        window: strip.Window.window
    }

    Rectangle {
        id: box

        width: strip.width
        height: 18
        radius: 4
        color: Theme.fill
        clip: true

        Accessible.role: Accessible.Graphic
        Accessible.name: qsTrId("settings.mousePage.reportsEvery8ms").arg(strip.rate / 125)

        Repeater {
            model: 64

            delegate: Rectangle {
                required property int index

                x: 3 + (box.width - 8) * Math.min(index / strip.count, 1)
                y: 3
                width: 2
                height: 12
                radius: 1
                color: Theme.inkDim
                opacity: Math.max(0, Math.min(1, strip.count - index))
                visible: opacity > 0.01
            }
        }

        Rectangle {
            id: scan

            width: 2
            height: 18
            color: Theme.accent
            opacity: strip.gate.running ? 1 : 0

            NumberAnimation on x {
                from: 0
                to: box.width
                duration: 2000
                loops: Animation.Infinite
                running: !Theme.reducedMotion && box.width > 0
                paused: running && !strip.gate.running
            }
        }
    }

    Text {
        text: qsTrId("settings.mousePage.msOfMovement")
        font.family: Theme.font
        font.pixelSize: Theme.fs(10)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
