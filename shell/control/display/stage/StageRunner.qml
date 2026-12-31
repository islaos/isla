pragma ComponentBehavior: Bound

// The square that crosses the illustration with its trail: the longer and brighter the trail, the slower the pixels.
import QtQuick
import qs.services.state

// Overdrive by its place among its choices (0 Off to 3 Strong, which also
// overshoots). One loop of 1.6 s that pauses with `gate`; under reduced
// motion the square rests in the middle.
Item {
    id: runner

    property int overdrive: 0
    property bool follow: false
    required property var gate

    readonly property color light: Theme.dark ? Theme.ink : Theme.overlay
    readonly property real trail: [0.55, 0.38, 0.22, 0.1][overdrive] ?? 0.55

    x: 112
    y: 92
    width: 18
    height: 18

    transform: Translate {
        id: move

        NumberAnimation on x {
            from: -116
            to: 136
            duration: 1600
            loops: Animation.Infinite
            running: !Theme.reducedMotion
            paused: running && !runner.gate.running
            onRunningChanged: if (!running)
                move.x = 0
        }
    }

    Faded {
        amount: runner.overdrive === 3 ? 0.7 : 0
        follow: runner.follow

        Rectangle {
            x: 9
            width: 18
            height: 18
            radius: 4
            color: Theme.attention
        }
    }

    Repeater {
        model: 3

        delegate: Faded {
            required property int index

            x: -16 * (index + 1)
            amount: runner.trail * (1 - index * 0.3)
            follow: runner.follow

            Rectangle {
                width: 18
                height: 18
                radius: 4
                color: runner.light
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: runner.light
    }
}
